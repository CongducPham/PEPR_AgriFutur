#!/bin/bash

# Creates a HydraScout multi-segment soil sensor device with 1 to 4 segments.
#
# --nb-segment is mandatory and gives the number of segments of the HydraScout probe (1 to 4).
# Each segment gives one soil humidity and one soil temperature logical sensor.
#   --nb-segment 1  ->  name 1HYDRASCOUT_<idx>, type 1hydrascout, HA blocks *_1hydrascout.yaml
#   --nb-segment 2  ->  name 2HYDRASCOUT_<idx>, type 2hydrascout, HA blocks *_2hydrascout.yaml
#   --nb-segment 3  ->  name 3HYDRASCOUT_<idx>, type 3hydrascout, HA blocks *_3hydrascout.yaml
#   --nb-segment 4  ->  name 4HYDRASCOUT_<idx>, type 4hydrascout, HA blocks *_4hydrascout.yaml
#
# LPP channels, segment 1 first (see create_full_hydrascout_device_with_dev_addr.sh):
#   soil humidity:    0, 2, 13, 14
#   soil temperature: 5, 10, 11, 12
#   battery voltage:  analogInput_6
#
# Ex: create_new_hydrascout.sh --nb-segment 4 1 F1
# creates a 4-segment HydraScout device named 4HYDRASCOUT_1 with address 26011DF1
# it is recommended to use F1, F2, F3,... to match the default address in the Generic_Simple_Sensor_Node code

# you can add parameter to indicate a specific device id to be assigned to the created device
# Ex: create_new_hydrascout.sh --nb-segment 4 1 F1 --dev-id 64425c0068f31909357de7c8
# you can add a parameter to indicate that initial values should not be inserted
# Ex: create_new_hydrascout.sh --nb-segment 4 1 F1 --no-init
# you can add a parameter to not delete the LAST_CREATED_DEVICE.txt file
# Ex: create_new_hydrascout.sh --nb-segment 4 1 F1 --no-delete
# you can add a parameter to only test the parameter handling, nothing is created
# Ex: create_new_hydrascout.sh --nb-segment 4 1 F1 --dry-run

# you can add 3 parameters to indicate full dev addr, appSKey and nwkSKey for a fully customized device
# Ex: create_new_hydrascout.sh --nb-segment 4 1 --dev-full-addr 260B4515 --appskey BEB72ECC54873DAB0AEE5478ADAB41B7 --nwkskey 262060AA21142DAF8D05902C54F34C58
#
# full addr is 32 bits (8 HEX digits), appSkey and nwkSKey are 128 bits (32 HEX digits)

# or, you can use the --dev-eui parameter to indicate a device EUI, typically for OTAA devices
# that will have the device address, appSKey and nwkSKey assigned by a Network Server (e.g. TTN or Chirpstack).
# Ex: create_new_hydrascout.sh --nb-segment 4 1 --no-init --dev-eui AC1F09FFFE12DA3F

SCRIPTS_DIR="/home/pi/scripts"

NB_SEGMENT=""

DRY_RUN=false
OPT_DRY_RUN=""

OPT_DEV_ID=""
OPT_NO_INIT=""
INIT_VALUE=true
DELETE_DEVICE_ID_FILE=true

DEV_FULL_ADDR=""
APPSKEY=""
NWKSKEY=""
DEV_EUI=""

OPT_DEV_FULL_ADDR=""
OPT_APPSKEY=""
OPT_NWKSKEY=""
OPT_DEV_EUI=""

POSITIONAL=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --nb-segment)
      NB_SEGMENT=$2
      shift 2
      ;;
    --dev-id)
      OPT_DEV_ID="--dev-id $2"
      shift 2
      ;;  
    --no-init)
      OPT_NO_INIT="--no-init"
      INIT_VALUE=false
      shift 1
      ;;
    --dev-full-addr)
      DEV_FULL_ADDR=$2
      OPT_DEV_FULL_ADDR="--dev-full-addr $2"
      shift 2
      ;;   
    --appskey)
      APPSKEY=$2
      OPT_APPSKEY="--appskey $2"
      shift 2
      ;;      
    --nwkskey)
      NWKSKEY=$2
      OPT_NWKSKEY="--nwkskey $2"
      shift 2
      ;;
    --dev-eui)
      DEV_EUI=$2
      OPT_DEV_EUI="--dev-eui $2"
      shift 2
      ;;
    --no-delete)
      DELETE_DEVICE_ID_FILE=false
      shift 1
      ;;
    --dry-run)
      DRY_RUN=true
      OPT_DRY_RUN="--dry-run"
      shift
      ;;      
    *)
      POSITIONAL+=("$1")
      shift
      ;;
  esac
done

set -- "${POSITIONAL[@]}"

if [[ "$NB_SEGMENT" != "1" && "$NB_SEGMENT" != "2" && "$NB_SEGMENT" != "3" && "$NB_SEGMENT" != "4" ]]; then
  echo "--nb-segment must be 1, 2, 3 or 4 (got: '${NB_SEGMENT}')"
  echo "Ex: create_new_hydrascout.sh --nb-segment 4 1 F1"
  exit 1
fi

if $DRY_RUN; then
  echo "--> DRY RUN mode for testing"
fi

# same name and type convention as the 2soil_temp / 3soil_temp devices
DEV_TYPE="${NB_SEGMENT}hydrascout"
DEFAULT_HYDRASCOUT_NAME="${NB_SEGMENT}HYDRASCOUT_${1}"

echo "Number of HydraScout segments: $NB_SEGMENT"
echo "Device type: $DEV_TYPE"

DEV_IDX="$1"
echo "Device idx: $DEV_IDX"

if [[ -n $DEV_EUI ]]; then
  echo "Device EUI: $DEV_EUI"
  DEFAULT_HYDRASCOUT_YAML_FILE=${DEFAULT_HYDRASCOUT_NAME,,}_${DEV_EUI,,}.yaml
elif [[ -n $DEV_FULL_ADDR ]]; then
  echo "Device address: $DEV_FULL_ADDR"
  DEFAULT_HYDRASCOUT_YAML_FILE=${DEFAULT_HYDRASCOUT_NAME,,}_${DEV_FULL_ADDR,,}.yaml
else
  DEV_ADDR="$2"
  echo "Device address: $DEV_ADDR"
  DEFAULT_HYDRASCOUT_YAML_FILE=${DEFAULT_HYDRASCOUT_NAME,,}_${DEV_ADDR,,}.yaml
fi

echo "Optional device id: $OPT_DEV_ID"
echo "Optional init value: $OPT_NO_INIT"
echo ${DEFAULT_HYDRASCOUT_NAME}
echo ${DEFAULT_HYDRASCOUT_YAML_FILE}

echo "Optional appSKey: $APPSKEY"
echo "Optional nwkSKey: $NWKSKEY"
echo "Optional device EUI: $DEV_EUI"

if [[ -n $DEV_EUI ]]; then
  if [[ ${#DEV_EUI} -ne 16 ]]; then
    echo "Device EUI: ${DEV_EUI} not ok"
    exit
  fi 
  echo "--> calling create_full_hydrascout_device_with_dev_addr.sh ${DEFAULT_HYDRASCOUT_NAME} --nb-segment ${NB_SEGMENT} $OPT_DRY_RUN $OPT_DEV_ID $OPT_NO_INIT $OPT_DEV_EUI"
  ${SCRIPTS_DIR}/create_full_hydrascout_device_with_dev_addr.sh ${DEFAULT_HYDRASCOUT_NAME} --nb-segment ${NB_SEGMENT} $OPT_DRY_RUN $OPT_DEV_ID $OPT_NO_INIT $OPT_DEV_EUI
else
  if [[ -n $DEV_FULL_ADDR ]]; then
    if [[ ${#DEV_FULL_ADDR} -eq 8 ]]; then
      echo "Device addr: ${DEV_FULL_ADDR} ok"
    else
      echo "Device addr: ${DEV_FULL_ADDR} not ok"
      exit    
    fi
  fi  

  if [[ -n $APPSKEY ]]; then
    if [[ ${#APPSKEY} -eq 32 ]]; then
      echo "appSKey: ${APPSKEY} ok"
    else
      echo "appSKey: ${APPSKEY} not ok"
      exit    
    fi    
  fi  

  if [[ -n $NWKSKEY ]]; then
    if [[ ${#NWKSKEY} -eq 32 ]]; then
      echo "nwkSKey: ${NWKSKEY} ok"
    else
      echo "nwkSKey: ${NWKSKEY} not ok"
      exit    
    fi    
  fi  
  
  if [[ -n $DEV_FULL_ADDR ]]; then
    echo "--> calling create_full_hydrascout_device_with_dev_addr.sh ${DEFAULT_HYDRASCOUT_NAME} --nb-segment ${NB_SEGMENT} $OPT_DRY_RUN $OPT_DEV_ID $OPT_NO_INIT $OPT_DEV_FULL_ADDR $OPT_APPSKEY $OPT_NWKSKEY"
    ${SCRIPTS_DIR}/create_full_hydrascout_device_with_dev_addr.sh ${DEFAULT_HYDRASCOUT_NAME} --nb-segment ${NB_SEGMENT} $OPT_DRY_RUN $OPT_DEV_ID $OPT_NO_INIT $OPT_DEV_FULL_ADDR $OPT_APPSKEY $OPT_NWKSKEY
  else
    echo "--> calling create_full_hydrascout_device_with_dev_addr.sh ${DEFAULT_HYDRASCOUT_NAME} --nb-segment ${NB_SEGMENT} $DEV_ADDR $OPT_DRY_RUN $OPT_DEV_ID $OPT_NO_INIT"
    ${SCRIPTS_DIR}/create_full_hydrascout_device_with_dev_addr.sh ${DEFAULT_HYDRASCOUT_NAME} --nb-segment ${NB_SEGMENT} $DEV_ADDR $OPT_DRY_RUN $OPT_DEV_ID $OPT_NO_INIT
  fi
fi

DEVICE=`cat ${SCRIPTS_DIR}/LAST_CREATED_DEVICE.txt`
echo "--> created device is $DEVICE"

#the soil humidity and soil temperature sensors of the ${NB_SEGMENT} segments are already created by create_full_hydrascout_device_with_dev_addr.sh
#so we only add the voltage monitor sensor
echo "--> calling create_only_voltage_monitor_sensor.sh $DEVICE"
if $DRY_RUN; then
  echo "--> DRY RUN: ${SCRIPTS_DIR}/create_only_voltage_monitor_sensor.sh $DEVICE"
else
  ${SCRIPTS_DIR}/create_only_voltage_monitor_sensor.sh $DEVICE
fi

if $INIT_VALUE; then

if $DRY_RUN; then
echo "--> DRY RUN: pushing initial battery value for device "
else
echo "--> Get token"
TOK=`curl -X POST "http://localhost/auth/token" -H  "accept: application/json" -H  "Content-Type: application/json" -d "{\"username\":\"admin\",\"password\":\"loragateway\"}" | tr -d '\"'`

DATE=`date +"%Y-%m-%dT%H:%M:%S.%3N%:z"`

echo "--> Add value -1"
curl -X POST "http://localhost/devices/${DEVICE}/sensors/analogInput_6/value" -H "accept: application/json" -H "Authorization: Bearer $TOK" -H  "Content-Type: application/json" -d "{\"value\":-1, \"time\":\"$DATE\"}"
fi
fi

if $DELETE_DEVICE_ID_FILE; then

#remove LAST_CREATED_DEVICE.txt
rm ${SCRIPTS_DIR}/LAST_CREATED_DEVICE.txt

fi

if $DRY_RUN; then
echo "--> DRY RUN: skip HA configuration (would use conf_block_${DEV_TYPE}.yaml and view_block_${DEV_TYPE}.yaml)"
exit
fi

### HA begin ###

HA_HOME="/home/pi/homeassistant"

if [ ! -f ${HA_HOME}/my_default_view.yaml ]
then
	echo "Creating Home Assistant init section for my_default_view.yaml"
	cp $HA_HOME/view_block_init.yaml $HA_HOME/my_default_view.yaml
else
	echo "Detected existing Home Assistant configuration file"	
fi

echo "Copy conf_block_${DEV_TYPE}.yaml into packages/${DEFAULT_HYDRASCOUT_YAML_FILE}"
cp ${HA_HOME}/conf_block_${DEV_TYPE}.yaml ${HA_HOME}/packages/${DEFAULT_HYDRASCOUT_YAML_FILE} 
sed -i "s/XXDEV/$DEVICE/g" ${HA_HOME}/packages/${DEFAULT_HYDRASCOUT_YAML_FILE}
sed -i "s/XXNAME/${DEFAULT_HYDRASCOUT_NAME}/g" ${HA_HOME}/packages/${DEFAULT_HYDRASCOUT_YAML_FILE}
sed -i "s/xxname/${DEFAULT_HYDRASCOUT_NAME,,}/g" ${HA_HOME}/packages/${DEFAULT_HYDRASCOUT_YAML_FILE}

echo "Adding into my_default_view.yaml"
cat ${HA_HOME}/view_block_${DEV_TYPE}.yaml >> ${HA_HOME}/my_default_view.yaml
sed -i "s/xxname/${DEFAULT_HYDRASCOUT_NAME,,}/g" ${HA_HOME}/my_default_view.yaml 

echo "Copy packages/${DEFAULT_HYDRASCOUT_YAML_FILE} to homeassistant:/config/packages"
docker cp ${HA_HOME}/packages/${DEFAULT_HYDRASCOUT_YAML_FILE} homeassistant:/config/packages
echo "Copy my_default_view.yaml to /opt/homeassistant/config/ui-lovelace.yaml"
sudo cp ${HA_HOME}/my_default_view.yaml /opt/homeassistant/config/ui-lovelace.yaml
echo "Done. Still need to restart Home Assistant and refresh your dashboard"
#if you do not want the lovelace yaml mode
#echo "Done. Still need to:"
#echo "	1/ Restart Home Assistant or reload all YAML configuration"
#echo "	2/ Copy-paste my_default_view.yaml in the HA Lovelace dashboard editor"
#echo "     > tail -n 100 ${HA_HOME}/my_default_view.yaml"

### HA end ###

