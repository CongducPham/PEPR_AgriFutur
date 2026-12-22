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

# you can add a parameter to only test the parameter handling, nothing is created
# Ex: create_full_hydrascout_device_with_dev_addr.sh --dry-run

SCRIPTS_DIR="/home/pi/scripts"
. ${SCRIPTS_DIR}/common.sh || exit 1

# XLPP channels of the HydraScout segments, segment 1 is the top segment (segment 0 in the Arduino code)
ALL_HUM_CHANNELS=(0 2 13 14)
ALL_TEMP_CHANNELS=(5 10 11 12)

NB_OPTION="--nb-segment"
parse_options "$@"
NB="${NB:-4}"
check_nb 1 4 "create_full_hydrascout_device_with_dev_addr.sh 4HYDRASCOUT_1 F1 --nb-segment 4"
check_dev_name "create_full_hydrascout_device_with_dev_addr.sh 4HYDRASCOUT_1 F1 --nb-segment 4"
check_lorawan_parameters "${POSITIONAL[1]}"

DEV_TYPE="${NB}hydrascout"

# keep only the channels of the first NB segments
HUM_CHANNELS=("${ALL_HUM_CHANNELS[@]:0:$NB}")
TEMP_CHANNELS=("${ALL_TEMP_CHANNELS[@]:0:$NB}")

SENSORS=""
for (( s=0; s<NB; s++ )); do
  SENSORS+=`sensor_json ${HUM_CHANNELS[$s]} "soil humidity" HydraScout $DEV_TYPE "Soil Humidity Segment $((s+1))"`","
done
for (( s=0; s<NB; s++ )); do
  SENSORS+=`sensor_json ${TEMP_CHANNELS[$s]} "degree Celsius" HydraScout $DEV_TYPE "Soil Temperature Segment $((s+1))"`","
done

get_token
#${SENSORS%,} removes the last comma
create_device $DEV_NAME HydraScout $DEV_TYPE "${SENSORS%,}"
make_lorawan

if $INIT_VALUE; then
  for ch in ${HUM_CHANNELS[@]}; do
    push_value temperatureSensor_${ch} -1
  done
  for ch in ${TEMP_CHANNELS[@]}; do
    push_value temperatureSensor_${ch} -99
  done
fi
