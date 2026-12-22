#!/bin/bash

# Ex: create_full_air_temp_hum_device_with_dev_addr.sh AIR_TEMP_HUM_1 C1
# this script creates a soil temperature sensor with AIR_TEMP_HUM_1 and dev addr 26011Dyy
# for ambiant air/hum, it is recommended to use C1, C2, C3,... for yy

# you can add a parameter to indicate a specific device id to be assigned to the created device
# Ex: create_full_air_temp_hum_device_with_dev_addr.sh AIR_TEMP_HUM_1 C1 --dev-id 64425c0068f31909357de7c8

# you can add a parameter to indicate that initial values should not be inserted
# Ex: create_full_air_temp_hum_device_with_dev_addr.sh AIR_TEMP_HUM_1 C1 --no-init

# you can add 3 parameters to indicate full dev addr, appSKey and nwkSKey for a customized device
# Ex: create_full_air_temp_hum_device_with_dev_addr.sh AIR_TEMP_HUM_1 --no-init --dev-full-addr 260B4515 --appskey BEB72ECC54873DAB0AEE5478ADAB41B7 --nwkskey 262060AA21142DAF8D05902C54F34C58
#
# full addr is 32 bits (8 HEX digits), appSkey and nwkSKey are 128 bits (32 HEX digits)

# or, you can use the --dev-eui parameter to indicate a device EUI, typically for OTAA devices
# that will have the device address, appSKey and nwkSKey assigned by a Network Server (e.g. TTN or Chirpstack).
# Ex: create_full_air_temp_hum_device_with_dev_addr.sh AIR_TEMP_HUM_1 --no-init --dev-eui AC1F09FFFE12DA3F

# you can add a parameter to only test the parameter handling, nothing is created
# Ex: create_full_air_temp_hum_device_with_dev_addr.sh AIR_TEMP_HUM_1 C1 --dry-run

SCRIPTS_DIR="/home/pi/scripts"
. ${SCRIPTS_DIR}/common.sh || exit 1

parse_options "$@"
check_dev_name "create_full_air_temp_hum_device_with_dev_addr.sh AIR_TEMP_HUM_1 C1"
check_lorawan_parameters "${POSITIONAL[1]}"

SENSOR_7=`sensor_json 7 "degree Celsius" "DHT/SHT" air_temp_hum "Ambiant Air Sensor"`
SENSOR_8=`sensor_json 8 "relative humidity" "DHT/SHT" air_temp_hum "Ambiant Air Sensor"`

get_token
create_device $DEV_NAME "DHT/SHT" air_temp_hum "${SENSOR_7},${SENSOR_8}"
make_lorawan

if $INIT_VALUE; then
  push_value temperatureSensor_7 -99
  push_value temperatureSensor_8 -1
fi
