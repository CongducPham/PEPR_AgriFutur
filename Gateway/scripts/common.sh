# Functions shared by the create_new_*.sh and create_full_*.sh scripts.
# This file is not run directly, it is loaded at the beginning of a script with:
#   SCRIPTS_DIR="/home/pi/scripts"
#   . ${SCRIPTS_DIR}/common.sh || exit 1
#
# A script then calls, in this order:
#   parse_options "$@"          read the options common to all devices
#   check_dev_idx               check the device index (create_new_*.sh)
#   check_dev_name              or check the device name (create_full_*.sh)
#   check_lorawan_parameters    check address, device EUI and keys
#   ... and the functions it needs below

API="http://localhost"
HA_HOME="/home/pi/homeassistant"
IIWA_CONFIG="/home/pi/intel-irris-waziapp/config"
LAST_DEVICE_FILE="${SCRIPTS_DIR}/LAST_CREATED_DEVICE.txt"

# device id shown with --dry-run
DRY_RUN_DEVICE="64425c0068f31909357de7c8"

# default appSKey and nwkSKey, matching the ones in the Arduino code
DEFAULT_KEY="23158D3BBC31E6AF670D195B5AED5525"

DATE=`date +"%Y-%m-%dT%H:%M:%S.%3N%:z"`

### messages ###

# stop the script with an error message and exit code 1
# LAST_CREATED_DEVICE.txt is removed so that a calling script, e.g. restore_device_sensor_values.sh,
# can not take the id of a previous device for the one that has not been created
die() {
  echo "ERROR: $*" >&2
  rm -f "$LAST_DEVICE_FILE"
  exit 1
}

warn() {
  echo "WARNING: $*" >&2
}

### parameters ###

# a script that has an option for its number of probes or segments sets NB_OPTION before calling parse_options
# Ex: NB_OPTION="--nb-segment"
# the value is then in NB, see also check_nb. The other scripts refuse this option
NB_OPTION=""

# read the options common to all devices, anything else is stored in POSITIONAL
# PASS_OPTIONS contains the options that create_new_*.sh gives to create_full_*.sh
parse_options() {
  DRY_RUN=false
  INIT_VALUE=true
  DELETE_DEVICE_ID_FILE=true
  DEV_ID=""
  DEV_FULL_ADDR=""
  APPSKEY=""
  NWKSKEY=""
  DEV_EUI=""
  NB=""
  POSITIONAL=()
  PASS_OPTIONS=()

  while [[ $# -gt 0 ]]; do
    # these options need a value
    case "$1" in
      --nb-temp|--nb-segment|--dev-id|--dev-full-addr|--appskey|--nwkskey|--dev-eui)
        if [[ -z "$2" || "$2" == --* ]]; then
          die "option $1 needs a value"
        fi
        ;;
    esac

    if [[ -n "$NB_OPTION" && "$1" == "$NB_OPTION" ]]; then
      NB="$2"
      shift 2
      continue
    fi

    case "$1" in
      --dev-id)        DEV_ID="$2";        PASS_OPTIONS+=("$1" "$2"); shift 2 ;;
      --dev-full-addr) DEV_FULL_ADDR="$2"; PASS_OPTIONS+=("$1" "$2"); shift 2 ;;
      --appskey)       APPSKEY="$2";       PASS_OPTIONS+=("$1" "$2"); shift 2 ;;
      --nwkskey)       NWKSKEY="$2";       PASS_OPTIONS+=("$1" "$2"); shift 2 ;;
      --dev-eui)       DEV_EUI="$2";       PASS_OPTIONS+=("$1" "$2"); shift 2 ;;
      --no-init)       INIT_VALUE=false;   PASS_OPTIONS+=("$1");      shift ;;
      --dry-run)       DRY_RUN=true;       PASS_OPTIONS+=("$1");      shift ;;
      --no-delete)     DELETE_DEVICE_ID_FILE=false;                   shift ;;
      --*)             die "unknown option $1" ;;
      *)               POSITIONAL+=("$1");                            shift ;;
    esac
  done

  if $DRY_RUN; then
    echo "--> DRY RUN mode for testing, nothing is created"
  fi
}

# check_nb <min> <max> <example>
check_nb() {
  if [[ ! "$NB" =~ ^[0-9]$ ]] || (( NB < $1 || NB > $2 )); then
    die "$NB_OPTION must be between $1 and $2 (got: '$NB'), e.g. $3"
  fi
}

# check_dev_idx <example>
# sets DEV_IDX, the index of the device used in its name, e.g. 1 for CAPACITIVE_1
check_dev_idx() {
  DEV_IDX="${POSITIONAL[0]}"
  if [[ ! "$DEV_IDX" =~ ^[A-Za-z0-9]+$ ]]; then
    die "need the device index and the last byte of the device address, e.g. $1"
  fi
}

# check_dev_name <example>
# sets DEV_NAME, the full name of the device, e.g. CAPACITIVE_1
check_dev_name() {
  DEV_NAME="${POSITIONAL[0]}"
  if [[ -z "$DEV_NAME" ]]; then
    die "need the device name and the last byte of the device address, e.g. $1"
  fi
}

# check_hex <label> <value> <number of HEX digits>
check_hex() {
  if [[ ! "$2" =~ ^[0-9A-Fa-f]{$3}$ ]]; then
    die "$1 must be $3 HEX digits (got: '$2')"
  fi
  echo "$1: $2 ok"
}

# check_lorawan_parameters <last byte of the device address>
# the last byte is only used without --dev-eui and without --dev-full-addr
# ADDR_TAG is what identifies the device in the name of its HA file
check_lorawan_parameters() {
  if [[ -n $DEV_EUI ]]; then
    check_hex "Device EUI" "$DEV_EUI" 16
    ADDR_TAG="$DEV_EUI"
  elif [[ -n $DEV_FULL_ADDR ]]; then
    check_hex "Device address" "$DEV_FULL_ADDR" 8
    ADDR_TAG="$DEV_FULL_ADDR"
  else
    check_hex "Last byte of device address" "$1" 2
    ADDR_TAG="$1"
    DEV_FULL_ADDR="26011D$1"
  fi

  if [[ -n $APPSKEY ]]; then check_hex "appSKey" "$APPSKEY" 32; else APPSKEY="$DEFAULT_KEY"; fi
  if [[ -n $NWKSKEY ]]; then check_hex "nwkSKey" "$NWKSKEY" 32; else NWKSKEY="$DEFAULT_KEY"; fi
}

### WaziGate API ###

# api <GET|POST> <path> [json]
# prints the answer of the gateway, returns an error if the gateway does not answer with code 200
api() {
  local args=(-s -X "$1" "${API}$2" -H "accept: application/json" -w '\n%{http_code}')
  local answer code

  if [[ -n $TOK ]]; then args+=(-H "Authorization: Bearer $TOK"); fi
  if [[ -n $3 ]]; then args+=(-H "Content-Type: application/json" -d "$3"); fi

  answer=`curl "${args[@]}"`
  # the HTTP code is on the last line, it is 000 when the gateway can not be reached
  code="${answer##*$'\n'}"
  answer="${answer%$'\n'*}"

  if [[ "$code" != "200" ]]; then
    echo "$1 $2 failed, HTTP code ${code:-000} ${answer}" >&2
    return 1
  fi
  echo "$answer"
}

get_token() {
  if $DRY_RUN; then return; fi
  echo "--> Get token"
  TOK=""
  TOK=`api POST /auth/token '{"username":"admin","password":"loragateway"}'` || die "no answer from WaziGate, is it started?"
  TOK=`echo "$TOK" | tr -d '"'`
}

# sensor_json <xlpp channel> <kind> <model> <type> <name> [additional meta]
# prints the JSON of a logical sensor named temperatureSensor_<xlpp channel>
# Ex of additional meta: '"sensor_dry_max":124,"sensor_wet_max":0'
sensor_json() {
  echo "{
    \"id\":\"temperatureSensor_$1\",
    \"kind\":\"\",
    \"meta\":
    {
      \"xlppChan\":$1,
      \"createdBy\":\"wazigate-lora\",
      \"kind\":\"$2\",
      \"model\":\"$3\",
      \"type\":\"$4\"${6:+,$6}
    },
    \"name\":\"$5\",
    \"quantity\":\"\",
    \"time\":\"$DATE\",
    \"unit\":\"\"
  }"
}

# create_device <name> <model> <type> <sensors, separated by a comma>
# sets DEVICE and writes it in LAST_CREATED_DEVICE.txt. Stops if the name already exists
# or if the gateway does not create the device
create_device() {
  local id_json="" json devices

  if [[ -n $DEV_ID ]]; then id_json="\"id\":\"${DEV_ID}\","; fi

  json="{
  \"actuators\":[],
  ${id_json}
  \"name\":\"$1\",
  \"meta\":
  {
    \"model\":\"$2\",
    \"type\":\"$3\"
  },
  \"sensors\":[$4]}"

  if $DRY_RUN; then
    DEVICE="$DRY_RUN_DEVICE"
    echo "--> DRY RUN: would create device $1 with"
    echo "$json"
  else
    devices=`api GET /devices` || die "can not read the list of devices"
    DEVICE=`echo "$devices" | jq -r --arg name "$1" '.[] | select(.name == $name) | .id'` || die "can not read the list of devices"
    if [[ -n $DEVICE ]]; then
      die "a device named $1 already exists, with id" $DEVICE
    fi

    echo "--> Create device $1"
    DEVICE=`api POST /devices "$json"` || die "device $1 not created"
    DEVICE=`echo "$DEVICE" | tr -d '"'`
    if [[ ! "$DEVICE" =~ ^[A-Za-z0-9_-]+$ ]]; then
      die "device $1 not created, unexpected device id '$DEVICE'"
    fi
  fi

  echo "$DEVICE" > "$LAST_DEVICE_FILE"
  echo "device $DEVICE"
  echo "		name: $1"
}

# make DEVICE a LoRaWAN device, OTAA if there is a device EUI, ABP otherwise
make_lorawan() {
  local lorawan

  echo "--> Make it LoRaWAN"
  if [[ -n $DEV_EUI ]]; then
    echo "Configure for OTAA, devEUI ${DEV_EUI}, profile Other"
    lorawan="{\"devEUI\":\"${DEV_EUI}\",\"profile\":\"Other\"}"
  else
    echo "Configure for ABP, devAddr ${DEV_FULL_ADDR}, devEUI AA555A00${DEV_FULL_ADDR}, profile WaziDev"
    lorawan="{\"appSKey\":\"${APPSKEY}\",\"devAddr\":\"${DEV_FULL_ADDR}\",\"devEUI\":\"AA555A00${DEV_FULL_ADDR}\",\"nwkSEncKey\":\"${NWKSKEY}\",\"profile\":\"WaziDev\"}"
  fi

  if $DRY_RUN; then return; fi
  api POST /devices/${DEVICE}/meta "{\"codec\":\"application/x-xlpp\",\"lorawan\":${lorawan}}" \
    || die "device $DEVICE is created but is not LoRaWAN, delete it with delete_device.sh $DEVICE and try again"
}

# push_value <sensor id> <value>
push_value() {
  echo "--> Add value $2 to $1"
  if $DRY_RUN; then return; fi
  api POST /devices/${DEVICE}/sensors/$1/value "{\"value\":$2, \"time\":\"$DATE\"}" || warn "no initial value for $1"
}

# set_sensor_meta <sensor id> <json>
set_sensor_meta() {
  echo "--> Set $2 for $1"
  if $DRY_RUN; then return; fi
  api POST /devices/${DEVICE}/sensors/$1/meta "$2" || warn "meta not set for $1"
}

# create_full_device <create_full script> <name>
# calls the create_full script with the options given to the create_new script, and sets DEVICE
create_full_device() {
  echo "--> calling $1 $2 ${POSITIONAL[1]} ${PASS_OPTIONS[*]}"
  "${SCRIPTS_DIR}/$1" "$2" ${POSITIONAL[1]} "${PASS_OPTIONS[@]}" || die "stopped, see the error above"

  DEVICE=`cat "$LAST_DEVICE_FILE"`
  echo "--> created device is $DEVICE"
}

# remove LAST_CREATED_DEVICE.txt, except with --no-delete
delete_device_id_file() {
  if $DELETE_DEVICE_ID_FILE; then rm -f "$LAST_DEVICE_FILE"; fi
}

# run one of the other scripts, or only show it with --dry-run
run_script() {
  echo "--> calling $*"
  if $DRY_RUN; then return; fi
  "${SCRIPTS_DIR}/$1" "${@:2}"
}

### Home Assistant ###

# add_to_home_assistant <name> <block>
# Ex: add_to_home_assistant TENSIOMETER_1 tensiometer
# uses conf_block_tensiometer.yaml and view_block_tensiometer.yaml
add_to_home_assistant() {
  local name="$1" lname="${1,,}" block="$2"
  local yaml_file="${lname}_${ADDR_TAG,,}.yaml"
  local view="${HA_HOME}/my_default_view.yaml"

  if $DRY_RUN; then
    echo "--> DRY RUN: skip HA configuration (would create packages/${yaml_file} from conf_block_${block}.yaml)"
    return
  fi

  if [ ! -f $view ]; then
    echo "Creating Home Assistant init section for my_default_view.yaml"
    cp ${HA_HOME}/view_block_init.yaml $view
  else
    echo "Detected existing Home Assistant configuration file"
  fi

  echo "Copy conf_block_${block}.yaml into packages/${yaml_file}"
  sed -e "s/XXDEV/$DEVICE/g" -e "s/XXNAME/$name/g" -e "s/xxname/$lname/g" \
    ${HA_HOME}/conf_block_${block}.yaml > ${HA_HOME}/packages/${yaml_file}

  # the card only depends on the device name: keep the existing one if the device has been deleted then created again
  if grep -q "^##start ${lname}\$" $view; then
    echo "$name is already in my_default_view.yaml"
  else
    echo "Adding into my_default_view.yaml"
    sed "s/xxname/$lname/g" ${HA_HOME}/view_block_${block}.yaml >> $view
  fi

  echo "Copy packages/${yaml_file} to /opt/homeassistant/config/packages"
  sudo cp ${HA_HOME}/packages/${yaml_file} /opt/homeassistant/config/packages
  echo "Copy my_default_view.yaml to /opt/homeassistant/config/ui-lovelace.yaml"
  sudo cp $view /opt/homeassistant/config/ui-lovelace.yaml
  echo "Done. Still need to restart Home Assistant and refresh your dashboard"
}

### IIWA ###

# add_to_iiwa <device index> <capacitive|tensiometer|2tensiometers>
add_to_iiwa() {
  if $DRY_RUN; then
    echo "--> DRY RUN: skip IIWA configuration (would add $DEVICE as $2)"
    return
  fi

  # work in a temporary directory, the 2 scripts below change the files of the current directory
  local tmpdir=`mktemp -d`
  (
    cd "$tmpdir" || exit 1
    echo "--> copy current IIWA configuration files from ${IIWA_CONFIG}"
    cp ${IIWA_CONFIG}/intel_irris_devices.json ${IIWA_CONFIG}/intel_irris_sensors_configurations.json . || exit 1

    echo "--> add $DEVICE to IIWA with default configuration"
    ${SCRIPTS_DIR}/add_to_iiwa_devices.sh $DEVICE $1 $2
    ${SCRIPTS_DIR}/add_to_iiwa_config.sh $DEVICE $2

    echo "--> copy updated IIWA configuration files to ${IIWA_CONFIG} and to IIWA container"
    cp *.json ${IIWA_CONFIG}/
    docker cp intel_irris_devices.json waziup.intel-irris-waziapp:/root/src/config
    docker cp intel_irris_sensors_configurations.json waziup.intel-irris-waziapp:/root/src/config
  ) || warn "$DEVICE not added to IIWA"
  rm -rf "$tmpdir"
}
