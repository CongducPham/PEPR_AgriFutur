#!/bin/bash

# Ex: create_full_capacitive_device_with_dev_addr.sh CAPACITIVE_1 AA
# this script creates a capacitive sensor named CAPACITIVE_1 and dev addr 26011Dyy
# for capacitive, it is recommended to use AA, AB, AC,... for yy

# you can add a parameter to indicate a specific device id to be assigned to the created device
# Ex: create_full_capacitive_device_with_dev_addr.sh CAPACITIVE_1 AA --dev-id 64425c0068f31909357de7c8

# you can add a parameter to indicate that initial values should not be inserted
# Ex: create_full_capacitive_device_with_dev_addr.sh CAPACITIVE_1 AA --no-init

# you can add 3 parameters to indicate full dev addr, appSKey and nwkSKey for a customized device
# Ex: create_full_capacitive_device_with_dev_addr.sh CAPACITIVE_1 --no-init --dev-full-addr 260B4515 --appskey BEB72ECC54873DAB0AEE5478ADAB41B7 --nwkskey 262060AA21142DAF8D05902C54F34C58
#
# full addr is 32 bits (8 HEX digits), appSkey and nwkSKey are 128 bits (32 HEX digits)

# or, you can use the --dev-eui parameter to indicate a device EUI, typically for OTAA devices
# that will have the device address, appSKey and nwkSKey assigned by a Network Server (e.g. TTN or Chirpstack).
# Ex: create_full_capacitive_device_with_dev_addr.sh CAPACITIVE_1 --no-init --dev-eui AC1F09FFFE12DA3F

# you can add a parameter to only test the parameter handling, nothing is created
# Ex: create_full_capacitive_device_with_dev_addr.sh CAPACITIVE_1 AA --dry-run

SCRIPTS_DIR="/home/pi/scripts"
. ${SCRIPTS_DIR}/common.sh || exit 1

parse_options "$@"
check_dev_name "create_full_capacitive_device_with_dev_addr.sh CAPACITIVE_1 AA"
check_lorawan_parameters "${POSITIONAL[1]}"

SENSOR_0=`sensor_json 0 "Raw value from SEN0308" SEN0308 capacitive "Soil Humidity Sensor" \
  '"sensor_dry_max":800,"sensor_wet_max":0,"sensor_n_interval":6,"value_index":0'`

get_token
create_device $DEV_NAME SEN0308 capacitive "${SENSOR_0}"
make_lorawan

if $INIT_VALUE; then
  push_value temperatureSensor_0 -1

  #we adopt the following rule: 0:very dry; 1:dry; 2:dry-wet 3-wet-dry; 4-wet; 5-very wet
  set_sensor_meta temperatureSensor_0 '{"value_index":5}'
fi
