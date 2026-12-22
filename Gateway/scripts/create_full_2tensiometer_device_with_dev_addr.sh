#!/bin/bash

# Ex: create_full_2tensiometer_device_with_dev_addr.sh 2TENSIOMETER_1 B1
# this script creates a device with 2 watermark sensors: 2TENSIOMETER_1 and dev addr 26011Dyy
# for watermark, it is recommended to use B1, B2, B3,... for yy

# you can add parameter to indicate a specific device id to be assigned to the created device
# Ex: create_full_2tensiometer_device_with_dev_addr.sh 2TENSIOMETER_1 B1 --dev-id 64425c0068f31909357de7c8

# you can add a parameter to indicate that initial values should not be inserted
# Ex: create_full_2tensiometer_device_with_dev_addr.sh 2TENSIOMETER_1 B1 --no-init

# you can add 3 parameters to indicate full dev addr, appSKey and nwkSKey for a customized device
# Ex: create_full_2tensiometer_device_with_dev_addr.sh 2TENSIOMETER_1 --no-init --dev-full-addr 260B4515 --appskey BEB72ECC54873DAB0AEE5478ADAB41B7 --nwkskey 262060AA21142DAF8D05902C54F34C58
#
# full addr is 32 bits (8 HEX digits), appSkey and nwkSKey are 128 bits (32 HEX digits)

# or, you can use the --dev-eui parameter to indicate a device EUI, typically for OTAA devices
# that will have the device address, appSKey and nwkSKey assigned by a Network Server (e.g. TTN or Chirpstack).
# Ex: create_full_2tensiometer_device_with_dev_addr.sh 2TENSIOMETER_1 --no-init --dev-eui AC1F09FFFE12DA3F

# you can add a parameter to only test the parameter handling, nothing is created
# Ex: create_full_2tensiometer_device_with_dev_addr.sh 2TENSIOMETER_1 B1 --dry-run

SCRIPTS_DIR="/home/pi/scripts"
. ${SCRIPTS_DIR}/common.sh || exit 1

parse_options "$@"
check_dev_name "create_full_2tensiometer_device_with_dev_addr.sh 2TENSIOMETER_1 B1"
check_lorawan_parameters "${POSITIONAL[1]}"

#additional meta of the sensors in centibars, and of the sensors giving the resistance divided by 10
META_CBAR='"sensor_dry_max":124,"sensor_wet_max":0,"sensor_n_interval":6,"value_index":0'
META_RES='"sensor_dry_max":18000,"sensor_wet_max":0,"sensor_n_interval":6,"value_index":0'

#watermark 1 uses temperatureSensor_0 and temperatureSensor_1, watermark 2 uses temperatureSensor_2 and temperatureSensor_3
SENSOR_0=`sensor_json 0 "centibars from WM200" WM200 2tensiometer "Watermark 1" "$META_CBAR"`
SENSOR_1=`sensor_json 1 "scaled value from WM200 real=x10" WM200 2tensiometer "Watermark 1" "$META_RES"`
SENSOR_2=`sensor_json 2 "centibars from WM200" WM200 2tensiometer "Watermark 2" "$META_CBAR"`
SENSOR_3=`sensor_json 3 "scaled value from WM200 real=x10" WM200 2tensiometer "Watermark 2" "$META_RES"`

get_token
create_device $DEV_NAME WM200 2tensiometer "${SENSOR_0},${SENSOR_1},${SENSOR_2},${SENSOR_3}"
make_lorawan

if $INIT_VALUE; then
  push_value temperatureSensor_0 255
  push_value temperatureSensor_1 3276
  push_value temperatureSensor_2 255
  push_value temperatureSensor_3 3276

  #we adopt the following rule: 0:very dry; 1:dry; 2:dry-wet 3-wet-dry; 4-wet; 5-very wet
  for ch in 0 1 2 3; do
    set_sensor_meta temperatureSensor_${ch} '{"value_index":5}'
  done
fi
