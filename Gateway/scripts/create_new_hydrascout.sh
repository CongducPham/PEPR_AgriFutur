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
. ${SCRIPTS_DIR}/common.sh || exit 1

NB_OPTION="--nb-segment"
parse_options "$@"
check_nb 1 4 "create_new_hydrascout.sh --nb-segment 4 1 F1"
check_dev_idx "create_new_hydrascout.sh --nb-segment 4 1 F1"
check_lorawan_parameters "${POSITIONAL[1]}"

DEV_TYPE="${NB}hydrascout"
DEV_NAME="${NB}HYDRASCOUT_${DEV_IDX}"

#create the device with the soil humidity and soil temperature sensors of all segments
PASS_OPTIONS+=(--nb-segment $NB)
create_full_device create_full_hydrascout_device_with_dev_addr.sh $DEV_NAME

#only the voltage monitor sensor has to be added
run_script create_only_voltage_monitor_sensor.sh $DEVICE

if $INIT_VALUE; then
  get_token
  push_value analogInput_6 -1
fi

delete_device_id_file

add_to_home_assistant $DEV_NAME $DEV_TYPE
