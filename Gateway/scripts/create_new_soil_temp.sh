#!/bin/bash

# Single script for soil temperature devices with 2 or 3 DS18B20 probes.
# It replaces create_new_2soil_temp.sh and create_new_3soil_temp.sh, which are
# kept as thin wrappers calling this script with --nb-temp 2 or --nb-temp 3.
#
# --nb-temp is mandatory and gives the number of soil temperature probes (2 or 3).
# Device name and device type are the same as with the former scripts:
#   --nb-temp 2  ->  name 2SOIL_TEMP_<idx>, type 2soil_temp, HA blocks *_2soil_temp.yaml
#   --nb-temp 3  ->  name 3SOIL_TEMP_<idx>, type 3soil_temp, HA blocks *_3soil_temp.yaml
#
# Probes use these LPP channels, in this order: 5, 10, 11
# (channel 5 is created by create_full_soil_temperature_device_with_dev_addr.sh)
#
# Ex: create_new_soil_temp.sh --nb-temp 2 1 D1
# Ex: create_new_soil_temp.sh --nb-temp 3 1 D1
# you can add parameter to indicate a specific device id to be assigned to the created device
# Ex: create_new_soil_temp.sh --nb-temp 3 1 D1 --dev-id 64425c0068f31909357de7c8
# you can add a parameter to indicate that initial values should not be inserted
# Ex: create_new_soil_temp.sh --nb-temp 3 1 D1 --no-init
# you can add a parameter to not delete the LAST_CREATED_DEVICE.txt file
# Ex: create_new_soil_temp.sh --nb-temp 3 1 D1 --no-delete
# you can add a parameter to only print what would be done
# Ex: create_new_soil_temp.sh --nb-temp 3 1 D1 --dry-run

# you can add 3 parameters to indicate full dev addr, appSKey and nwkSKey for a fully customized device
# Ex: create_new_soil_temp.sh --nb-temp 3 1 --dev-full-addr 260B4515 --appskey BEB72ECC54873DAB0AEE5478ADAB41B7 --nwkskey 262060AA21142DAF8D05902C54F34C58
#
# full addr is 32 bits (8 HEX digits), appSkey and nwkSKey are 128 bits (32 HEX digits)

# or, you can use the --dev-eui parameter to indicate a device EUI, typically for OTAA devices
# that will have the device address, appSKey and nwkSKey assigned by a Network Server (e.g. TTN or Chirpstack).
# Ex: create_new_soil_temp.sh --nb-temp 3 1 --no-init --dev-eui AC1F09FFFE12DA3F

SCRIPTS_DIR="/home/pi/scripts"
. ${SCRIPTS_DIR}/common.sh || exit 1

# LPP channel of each soil temperature probe, probe 1 first
SOIL_TEMP_LPP_CHANNELS=(5 10 11)

NB_OPTION="--nb-temp"
parse_options "$@"
check_nb 2 3 "create_new_soil_temp.sh --nb-temp 2 1 D1"
check_dev_idx "create_new_soil_temp.sh --nb-temp 2 1 D1"
check_lorawan_parameters "${POSITIONAL[1]}"

DEV_TYPE="${NB}soil_temp"
DEV_NAME="${NB}SOIL_TEMP_${DEV_IDX}"

#create the device with probe 1, on lpp channel 5
create_full_device create_full_soil_temperature_device_with_dev_addr.sh $DEV_NAME

#add soil temperature probes 2..NB, probe i is named Soil Temperature Sensor i
for (( i=2; i<=NB; i++ )); do
  run_script create_only_temperature_sensor.sh $DEVICE ${SOIL_TEMP_LPP_CHANNELS[$((i-1))]} $i
done

#add the voltage monitor sensor
run_script create_only_voltage_monitor_sensor.sh $DEVICE

if $INIT_VALUE; then
  get_token
  #probe 1 is initialized by create_full_soil_temperature_device_with_dev_addr.sh
  for (( i=2; i<=NB; i++ )); do
    push_value temperatureSensor_${SOIL_TEMP_LPP_CHANNELS[$((i-1))]} -99
  done
  push_value analogInput_6 -1
fi

delete_device_id_file

add_to_home_assistant $DEV_NAME $DEV_TYPE
