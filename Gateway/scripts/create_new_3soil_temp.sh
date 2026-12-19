#!/bin/bash

# Kept for compatibility (boot/*/gw-auto-config.sh, restore_device_sensor_values.sh, ...).
# Creates a soil temperature device with 3 probes, named 3SOIL_TEMP_<idx>, type 3soil_temp.
# All options of create_new_soil_temp.sh are accepted, e.g.
# Ex: create_new_3soil_temp.sh 1 D1
# Ex: create_new_3soil_temp.sh 1 D1 --dry-run
# Ex: create_new_3soil_temp.sh 1 --no-init --dev-eui AC1F09FFFE12DA3F

exec /home/pi/scripts/create_new_soil_temp.sh --nb-temp 3 "$@"