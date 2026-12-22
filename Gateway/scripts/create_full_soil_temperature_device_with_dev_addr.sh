#!/bin/bash

# Ex: create_full_soil_temperature_device_with_dev_addr.sh 2SOIL_TEMP_1 D1
# this script creates a soil temperature sensor with 2SOIL_TEMP_1 and dev addr 26011Dyy
# for soil temperature, it is recommended to use D1, D2, D3,... for yy

# you can add a parameter to indicate a specific device id to be assigned to the created device
# Ex: create_full_soil_temperature_device_with_dev_addr.sh 2SOIL_TEMP_1 D1 --dev-id 64425c0068f31909357de7c8

# you can add a parameter to indicate that initial values should not be inserted
# Ex: create_full_soil_temperature_device_with_dev_addr.sh 2SOIL_TEMP_1 D1 --no-init

# you can add 3 parameters to indicate full dev addr, appSKey and nwkSKey for a customized device
# Ex: create_full_soil_temperature_device_with_dev_addr.sh 2SOIL_TEMP_1 --no-init --dev-full-addr 260B4515 --appskey BEB72ECC54873DAB0AEE5478ADAB41B7 --nwkskey 262060AA21142DAF8D05902C54F34C58
#
# full addr is 32 bits (8 HEX digits), appSkey and nwkSKey are 128 bits (32 HEX digits)

# or, you can use the --dev-eui parameter to indicate a device EUI, typically for OTAA devices
# that will have the device address, appSKey and nwkSKey assigned by a Network Server (e.g. TTN or Chirpstack).
# Ex: create_full_soil_temperature_device_with_dev_addr.sh 2SOIL_TEMP_1 --no-init --dev-eui AC1F09FFFE12DA3F

# you can add a parameter to only test the parameter handling, nothing is created
# Ex: create_full_soil_temperature_device_with_dev_addr.sh 2SOIL_TEMP_1 D1 --dry-run

SCRIPTS_DIR="/home/pi/scripts"
. ${SCRIPTS_DIR}/common.sh || exit 1

parse_options "$@"
check_dev_name "create_full_soil_temperature_device_with_dev_addr.sh 2SOIL_TEMP_1 D1"
check_lorawan_parameters "${POSITIONAL[1]}"

# if $DEV_NAME starts with "2", e.g. 2SOIL_TEMP, then device type is 2soil_temp
# if $DEV_NAME starts with "3", e.g. 3SOIL_TEMP, then device type is 3soil_temp
if [[ "$DEV_NAME" != [23]* ]]; then
  die "the device name must start with 2 or 3, e.g. 2SOIL_TEMP_1 (got: '$DEV_NAME')"
fi
DEV_TYPE="${DEV_NAME:0:1}soil_temp"

#only probe 1 is created here, the other ones are added by create_new_soil_temp.sh
SENSOR_5=`sensor_json 5 "degree Celsius" DS18B20 $DEV_TYPE "Soil Temperature Sensor 1"`

get_token
create_device $DEV_NAME DS18B20 $DEV_TYPE "${SENSOR_5}"
make_lorawan

if $INIT_VALUE; then
  push_value temperatureSensor_5 -99
fi
