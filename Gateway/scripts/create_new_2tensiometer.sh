#!/bin/bash

# Ex: create_new_2tensiometer.sh 1 B1
# you can add parameter to indicate a specific device id to be assigned to the created device
# Ex: create_new_2tensiometer.sh 1 B1 --dev-id 64425c0068f31909357de7c8
# you can add a parameter to indicate that initial values should not be inserted
# Ex: create_new_2tensiometer.sh 1 B1 --no-init
# you can add a parameter to not delete the LAST_CREATED_DEVICE.txt file
# Ex: create_new_2tensiometer.sh 1 B1 --no-delete

# you can add 3 parameters to indicate full dev addr, appSKey and nwkSKey for a fully customized device
# Ex: create_new_2tensiometer.sh 1 --dev-full-addr 260B4515 --appskey BEB72ECC54873DAB0AEE5478ADAB41B7 --nwkskey 262060AA21142DAF8D05902C54F34C58
#
# full addr is 32 bits (8 HEX digits), appSkey and nwkSKey are 128 bits (32 HEX digits)

# or, you can use the --dev-eui parameter to indicate a device EUI, typically for OTAA devices
# that will have the device address, appSKey and nwkSKey assigned by a Network Server (e.g. TTN or Chirpstack).
# Ex: create_new_2tensiometer.sh 1 --no-init --dev-eui AC1F09FFFE12DA3F

# you can add a parameter to only test the parameter handling, nothing is created
# Ex: create_new_2tensiometer.sh 1 B1 --dry-run

SCRIPTS_DIR="/home/pi/scripts"
. ${SCRIPTS_DIR}/common.sh || exit 1

parse_options "$@"
check_dev_idx "create_new_2tensiometer.sh 1 B1"
check_lorawan_parameters "${POSITIONAL[1]}"

DEV_NAME="2TENSIOMETER_${DEV_IDX}"

#create the device with the 2 sensors (centibars and resistance) of each watermark
create_full_device create_full_2tensiometer_device_with_dev_addr.sh $DEV_NAME

#add the soil temperature sensor and the voltage monitor sensor
run_script create_only_temperature_sensor.sh $DEVICE
run_script create_only_voltage_monitor_sensor.sh $DEVICE

if $INIT_VALUE; then
  get_token
  push_value temperatureSensor_5 -99
  push_value analogInput_6 -1
fi

delete_device_id_file

add_to_home_assistant $DEV_NAME 2tensiometer
add_to_iiwa $DEV_IDX 2tensiometers
