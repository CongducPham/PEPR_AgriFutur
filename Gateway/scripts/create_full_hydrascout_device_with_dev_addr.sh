#!/bin/bash

# Ex: create_full_hydrascout_device_with_dev_addr.sh 4HYDRASCOUT_1 F1 --nb-segment 4
# this script creates a 4-segment HydraScout soil sensor device named 4HYDRASCOUT_1 and dev addr 26011Dyy
# for HydraScout, it is recommended to use F1, F2, F3,... for yy
#
# --nb-segment gives the number of segments (1 to 4), 4 if not given.
# Only the logical sensors of the first nb-segment segments are created, and the device type
# (meta.type of the device and of each sensor) is <nb-segment>hydrascout, e.g. 2hydrascout
#
# XLPP channels used by the Generic_Simple_Sensor_Node code for the HydraScout:
#   ch0:     soil humidity, segment 0 (same channel as single-segment soil humidity sensors)
#   ch2:     soil humidity, segment 1 (same channel as 2tensiometer soil humidity sensors)
#   ch13-14: soil humidity, segments 2-3
#   ch5:     soil temperature, segment 0 (same channel as single soil temperature sensors)
#   ch10-11: soil temperature, segments 1 to 2 (same channel as 2soil_temp and 3soil_temp sensors)
#   ch12:    soil temperature, segment 3
#   ch6:     battery voltage (added by create_new_hydrascout.sh)

# you can add a parameter to indicate a specific device id to be assigned to the created device
# Ex: create_full_hydrascout_device_with_dev_addr.sh 4HYDRASCOUT_1 F1 --nb-segment 4 --dev-id 64425c0068f31909357de7c8

# you can add a parameter to indicate that initial values should not be inserted
# Ex: create_full_hydrascout_device_with_dev_addr.sh 4HYDRASCOUT_1 F1 --nb-segment 4 --no-init

# you can add 3 parameters to indicate full dev addr, appSKey and nwkSKey for a customized device
# Ex: create_full_hydrascout_device_with_dev_addr.sh 4HYDRASCOUT_1 --nb-segment 4 --no-init --dev-full-addr 260B4515 --appskey BEB72ECC54873DAB0AEE5478ADAB41B7 --nwkskey 262060AA21142DAF8D05902C54F34C58
#
# full addr is 32 bits (8 HEX digits), appSkey and nwkSKey are 128 bits (32 HEX digits)

# or, you can use the --dev-eui parameter to indicate a device EUI, typically for OTAA devices
# that will have the device address, appSKey and nwkSKey assigned by a Network Server (e.g. TTN or Chirpstack).
# Ex: create_full_hydrascout_device_with_dev_addr.sh 4HYDRASCOUT_1 --nb-segment 4 --no-init --dev-eui AC1F09FFFE12DA3F

if [ $# -eq 0 ]
  then
    echo "No arguments supplied"
    echo "Need the device name index and the last byte of the device address"
    echo "e.g. create_full_hydrascout_device_with_dev_addr.sh 4HYDRASCOUT_1 F1 --nb-segment 4"
    exit
fi

DRY_RUN=false

NB_SEGMENT=4

DEV_ID=""
INIT_VALUE=true

DEV_FULL_ADDR=""
APPSKEY=""
NWKSKEY=""
DEV_EUI=""

POSITIONAL=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --nb-segment)
      NB_SEGMENT=$2
      shift 2
      ;;
    --dev-id)
      DEV_ID="$2"
      shift 2
      ;;
    --no-init)
      INIT_VALUE=false
      shift 1
      ;;
    --dev-full-addr)
      DEV_FULL_ADDR=$2
      shift 2
      ;;   
    --appskey)
      APPSKEY=$2
      shift 2
      ;;      
    --nwkskey)
      NWKSKEY=$2
      shift 2
      ;;
    --dev-eui)
      DEV_EUI=$2
      shift 2
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;      
    *)
      POSITIONAL+=("$1")
      shift
      ;;
  esac
done

set -- "${POSITIONAL[@]}"

if $DRY_RUN; then
  echo "--> DRY RUN mode for testing"
fi 

if [[ "$NB_SEGMENT" != "1" && "$NB_SEGMENT" != "2" && "$NB_SEGMENT" != "3" && "$NB_SEGMENT" != "4" ]]; then
  echo "--nb-segment must be 1, 2, 3 or 4 (got: '${NB_SEGMENT}')"
  exit 1
fi

DEV_TYPE="${NB_SEGMENT}hydrascout"

DEV_NAME="$1"
echo "Device name: $DEV_NAME"
echo "Number of HydraScout segments: $NB_SEGMENT"
echo "Device type: $DEV_TYPE"

echo "Optional device id: $DEV_ID"
echo "Optional init value: $INIT_VALUE"
echo "Optional appSKey: $APPSKEY"
echo "Optional nwkSKey: $NWKSKEY"
echo "Optional device EUI: $DEV_EUI"

if [[ -n $DEV_FULL_ADDR ]]; then
  if [[ ${#DEV_FULL_ADDR} -ne 8 ]]; then
    echo "Device addr: ${DEV_FULL_ADDR} not ok"
    exit    
  fi
else
  DEV_ADDR=$2
  DEV_FULL_ADDR="26011D${DEV_ADDR}"
fi  

if [[ -n $DEV_EUI ]]; then
  if [[ ${#DEV_EUI} -ne 16 ]]; then
    echo "Device EUI: ${DEV_EUI} not ok"
    exit
  fi
  echo "Device EUI: ${DEV_EUI} ok"
else
  #if there is no device EUI then we show the device address
  echo "Device addr: ${DEV_FULL_ADDR} ok"
fi

if [[ -n $APPSKEY ]]; then
  if [[ ${#APPSKEY} -eq 32 ]]; then
    echo "appSKey: ${APPSKEY} ok"
  else
    echo "appSKey: ${APPSKEY} not ok"
    exit    
  fi   
else
  #default appSKey matching the one in the Arduino code
  APPSKEY="23158D3BBC31E6AF670D195B5AED5525"     
fi  

if [[ -n $NWKSKEY ]]; then
  if [[ ${#NWKSKEY} -eq 32 ]]; then
    echo "nwkSKey: ${NWKSKEY} ok"
  else
    echo "nwkSKey: ${NWKSKEY} not ok"
    exit    
  fi
else
  #default nwkSKey matching the one in the Arduino code
  NWKSKEY="23158D3BBC31E6AF670D195B5AED5525"      
fi   

if [[ -n "$DEV_ID" ]]; then
  echo "--> Create new HydraScout device with specific device id $DEV_ID"
  DEV_ID_JSON="\"id\":\"${DEV_ID}\","
else
  echo "--> Create new HydraScout device"
  DEV_ID_JSON=""
fi

echo "--> Get token"
TOK=`curl -X POST "http://localhost/auth/token" -H  "accept: application/json" -H  "Content-Type: application/json" -d "{\"username\":\"admin\",\"password\":\"loragateway\"}" | tr -d '\"'`

#DATE=`date +"%Y-%m-%dT06:00:00.001Z"`
DATE=`date +"%Y-%m-%dT%H:%M:%S.%3N%:z"`

echo "--> Use date of $DATE"

# XLPP channels of the HydraScout segments, segment 1 is the top segment (segment 0 in the Arduino code)
ALL_HUM_CHANNELS=(0 2 13 14)
ALL_TEMP_CHANNELS=(5 10 11 12)

# keep only the channels of the first NB_SEGMENT segments
HUM_CHANNELS=("${ALL_HUM_CHANNELS[@]:0:$NB_SEGMENT}")
TEMP_CHANNELS=("${ALL_TEMP_CHANNELS[@]:0:$NB_SEGMENT}")

# build the JSON of one logical sensor: sensor_json <xlpp channel> <kind> <name>
sensor_json() {
  echo "{
    \"id\":\"temperatureSensor_${1}\",
    \"kind\":\"\",
    \"meta\":
    {
      \"xlppChan\":${1},
      \"createdBy\":\"wazigate-lora\",
      \"kind\":\"${2}\",
      \"model\":\"HydraScout\",
      \"type\":\"${DEV_TYPE}\"
    },
    \"name\":\"${3}\",
    \"quantity\":\"\",
    \"time\":\"$DATE\",
    \"unit\":\"\"
  }"
}

SENSORS_JSON=""
for (( s=0; s<NB_SEGMENT; s++ )); do
  SENSORS_JSON="${SENSORS_JSON}$(sensor_json ${HUM_CHANNELS[$s]} "soil humidity" "Soil Humidity Segment $((s+1))"),"
done
for (( s=0; s<NB_SEGMENT; s++ )); do
  SENSORS_JSON="${SENSORS_JSON}$(sensor_json ${TEMP_CHANNELS[$s]} "degree Celsius" "Soil Temperature Segment $((s+1))"),"
done
#remove last comma
SENSORS_JSON="${SENSORS_JSON%,}"

DEVICE_JSON="{
  \"actuators\":[],
  ${DEV_ID_JSON}
  \"name\":\"${DEV_NAME}\",
  \"meta\":
  {
    \"model\":\"HydraScout\",
    \"type\":\"${DEV_TYPE}\"
  },
  \"sensors\":[${SENSORS_JSON}]}"

if $DRY_RUN; then
DEVICE="64425c0068f31909357de7c8"
echo "--> DRY RUN: Creating device $DEVICE with"
echo "${DEVICE_JSON}"
else
DEVICE=`curl -X POST "http://localhost/devices" -H "accept: application/json" -H "Authorization: Bearer $TOK" -H  "Content-Type: application/json" -d "${DEVICE_JSON}" | tr -d '\"'`
fi

echo $DEVICE > /home/pi/scripts/LAST_CREATED_DEVICE.txt
echo "device $DEVICE"
echo "		name: ${DEV_NAME}"
echo "		with ${NB_SEGMENT} Soil Humidity and ${NB_SEGMENT} Soil Temperature segments from HydraScout"

echo "--> Make it LoRaWAN"

if [[ -n $DEV_EUI ]]; then
  #mainly for OTAA devices
  echo "Configure for OTAA"
  echo "devEUI: ${DEV_EUI}"
  echo "profile: Other"
  if $DRY_RUN; then
  echo "--> DRY RUN: setting LoRaWAN for OTAA"
  else
  curl -X POST "http://localhost/devices/${DEVICE}/meta" -H "accept: application/json" -H "Authorization: Bearer $TOK" -H  "Content-Type: application/json" -d  "{\"codec\":\"application/x-xlpp\",\"lorawan\":{\"devEUI\":\"${DEV_EUI}\",\"profile\":\"Other\"}}"
  fi
else
  echo "Configure for ABP"
  echo "devAddr: ${DEV_FULL_ADDR}"
  echo "devEUI: AA555A00${DEV_FULL_ADDR}"
  echo "appSKey: ${APPSKEY}"
  echo "nwkSEncKey: ${NWKSKEY}"
  echo "profile: WaziDev"
  if $DRY_RUN; then
  echo "--> DRY RUN: setting LoRaWAN for ABP"
  else
  curl -X POST "http://localhost/devices/${DEVICE}/meta" -H "accept: application/json" -H "Authorization: Bearer $TOK" -H  "Content-Type: application/json" -d  "{\"codec\":\"application/x-xlpp\",\"lorawan\":{\"appSKey\":\"${APPSKEY}\",\"devAddr\":\"${DEV_FULL_ADDR}\",\"devEUI\":\"AA555A00${DEV_FULL_ADDR}\",\"nwkSEncKey\":\"${NWKSKEY}\",\"profile\":\"WaziDev\"}}"
  fi
fi

if $INIT_VALUE; then

for ch in ${HUM_CHANNELS[@]}; do
  if $DRY_RUN; then
  echo "--> DRY RUN: Add value -1 to temperatureSensor_${ch}"
  else
  echo "--> Add value -1 to temperatureSensor_${ch}"
  curl -X POST "http://localhost/devices/${DEVICE}/sensors/temperatureSensor_${ch}/value" -H "accept: application/json" -H "Authorization: Bearer $TOK" -H  "Content-Type: application/json" -d "{\"value\":-1, \"time\":\"$DATE\"}"
  fi
done

for ch in ${TEMP_CHANNELS[@]}; do
  if $DRY_RUN; then
  echo "--> DRY RUN: Add value -99 to temperatureSensor_${ch}"
  else
  echo "--> Add value -99 to temperatureSensor_${ch}"
  curl -X POST "http://localhost/devices/${DEVICE}/sensors/temperatureSensor_${ch}/value" -H "accept: application/json" -H "Authorization: Bearer $TOK" -H  "Content-Type: application/json" -d "{\"value\":-99, \"time\":\"$DATE\"}"
  fi
done

fi
