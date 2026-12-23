#!/bin/bash

# this script pushes hard-coded values for selected sensors of selected devices
# we use this script manly to build a demo for taking pictures/screenshots
# you can edit this script to add new device types as the script is not exhaustive
#
# Here are the list of logical sensor name (for the Wazigate gateway) that are used:
#
# temperatureSensor_0: soil humidity for capacitive
# temperatureSensor_0: for centibar from first watermark
# temperatureSensor_0: HydraScout soil humidity, segment 0 (first)
# temperatureSensor_1: for raw resistance value from first watermark
# temperatureSensor_2: for centibar from second watermark
# temperatureSensor_2: HydraScout soil humidity, segment 1 (second)
# temperatureSensor_3: for raw resistance value from second watermark
# temperatureSensor_5: first soil temperature, 1st DS18B20
# temperatureSensor_5: HydraScout soil temperature, segment 0 (first)
# analogInput_6: battery voltage
# temperatureSensor_7: ambiant air temperature (e.g. DHT/SHT or SCD30/SCD40)
# temperatureSensor_8: ambiant air humidity (e.g. DHT/SHT or SCD30/SCD40)
# temperatureSensor_9: CO2 (SCD30)
# temperatureSensor_10: 2nd soil temperature, 2nd DS18B20
# temperatureSensor_10: HydraScout soil temperature, segment 1 (second)
# temperatureSensor_11: 3rd soil temperature, 3rd DS18B20
# temperatureSensor_11: HydraScout soil temperature, segment 2 (third)
# temperatureSensor_12: HydraScout soil temperature, segment 3 (fourth)
# temperatureSensor_13: HydraScout soil humidity, segment 2 (third)
# temperatureSensor_14: HydraScout soil humidity, segment 3 (fourth)
# imagePkt: image packet for LoRaCAM-AI device
# analogInput_10: #packets for last image for LoRaCAM-AI stat device
# analogInput_11: #kbytes for last image for LoRaCAM-AI stat device
# analogInput_12: time on air for last image for LoRaCAM-AI stat device
# analogInput_13: measured luminosity for last image for LoRaCAM-AI stat device
#
# Ex: ./push_device_example_values.sh CAPACITIVE_1 TENSIOMETER_1
#
# With --periodic, values are pushed again and again until the script is stopped. They are randomized
# around the values written in this script. The period is in seconds, 60 by default
# Ex: ./push_device_example_values.sh --periodic CAPACITIVE_1 TENSIOMETER_1
# Ex: ./push_device_example_values.sh --periodic 300 CAPACITIVE_1 TENSIOMETER_1
#
# To run it in background, even after closing the terminal:
# Ex: nohup ./push_device_example_values.sh --periodic 60 CAPACITIVE_1 > /tmp/push_example.log 2>&1 &
# and to stop it:
# Ex: pkill -f push_device_example_values.sh
#
# LoRaCAM-AI images can not be randomized, with --periodic they are only pushed the first time

SCRIPTS_DIR="/home/pi/scripts"
# for api()
. ${SCRIPTS_DIR}/common.sh || exit 1

# with --periodic, default maximum difference with the value written in this script, in percent
VARIATION=5

usage() {
    echo "Usage: $0 [--periodic [SECONDS]] DEVICE_NAME [DEVICE_NAME ...]"
    exit 1
}

PERIOD=0
DEVICE_NAMES=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        --periodic)
            PERIOD=60
            if [[ "$2" =~ ^[0-9]+$ ]]; then
                PERIOD=$((10#$2))
                if [[ $PERIOD -eq 0 ]]; then
                    echo "the period must be at least 1 second"
                    exit 1
                fi
                shift
            fi
            ;;
        --*)
            echo "unknown option $1"
            usage
            ;;
        *)
            DEVICE_NAMES+=("$1")
            ;;
    esac
    shift
done

if [[ ${#DEVICE_NAMES[@]} -eq 0 ]]; then
    usage
fi

# becomes true when at least one of the given names is a device of this script
FOUND_NAME=false
FIRST_ROUND=true

should_process() {
    local device="$1"
    shift

    for arg in "$@"; do
        if [[ "$arg" == "$device" ]]; then
            FOUND_NAME=true
            return 0
        fi
    done

    return 1
}

# get_device_id <device name>
# the name must be exactly the same, show_device_by_name.sh would also find 2TENSIOMETER_1 for TENSIOMETER_1
get_device_id() {
    api GET /devices | jq -r --arg name "$1" 'first(.[] | select(.name == $name) | .id)'
}

# randomize <value> [max difference]
# prints a random value around the given value, with the same number of decimals
# the max difference is VARIATION percent of the value if it is not given
randomize() {
    local decimals=""
    if [[ "$1" == *.* ]]; then decimals="${1#*.}"; fi

    # LC_ALL=C to always have a dot and not a comma for decimals
    LC_ALL=C awk -v value="$1" -v diff="$2" -v percent="$VARIATION" -v decimals="${#decimals}" -v rnd="$RANDOM" 'BEGIN {
        if (diff == "") diff = value * percent / 100
        printf "%.*f", decimals, value + diff * (2 * rnd / 32767 - 1)
    }'
}

# push_value <sensor id> <value> [max difference with --periodic]
# push to device DEV_ID, the value is randomized with --periodic
push_value() {
    local value="$2"
    if [[ $PERIOD -gt 0 ]]; then value=`randomize "$2" "$3"`; fi

    if api POST /devices/${DEV_ID}/sensors/$1/value "{\"value\":$value, \"time\":\"`date +"%Y-%m-%dT%H:%M:%S.%3N%:z"`\"}" > /dev/null; then
        echo "$DEV_ID $1 $value"
    fi
}

# push_image <file>
push_image() {
    if $FIRST_ROUND; then
        /home/pi/scripts/loracam-ai/push_loracam_example_image.sh $DEV_ID $1
    fi
}

# push once the values of all the devices given in parameter
push_devices() {

TOK=""
TOK=`api POST /auth/token '{"username":"admin","password":"loragateway"}' | tr -d '"'`
if [[ -z "$TOK" ]]; then
  echo "no answer from WaziGate, is it started?"
  return 1
fi

# CAPACITIVE_1
if should_process "CAPACITIVE_1" "$@"; then
  DEV_ID=`get_device_id CAPACITIVE_1`
  
  if [[ -n "$DEV_ID" ]]; then
    push_value temperatureSensor_0 215
    push_value analogInput_6 2.88 0.02
  else
    echo "no CAPACITIVE_1"
  fi
fi

# TENSIOMETER_1
if should_process "TENSIOMETER_1" "$@"; then
  DEV_ID=`get_device_id TENSIOMETER_1`
  
  if [[ -n "$DEV_ID" ]]; then
    push_value temperatureSensor_0 11.7
    push_value temperatureSensor_1 166.5
    push_value temperatureSensor_5 14.6
    push_value analogInput_6 2.98 0.02
  else
    echo "no TENSIOMETER_1"
  fi
fi

# CO2_1
if should_process "CO2_1" "$@"; then
  DEV_ID=`get_device_id CO2_1`
  
  if [[ -n "$DEV_ID" ]]; then
    push_value temperatureSensor_7 21.4
    push_value temperatureSensor_8 57.2
    push_value temperatureSensor_9 656.8
    push_value analogInput_6 4.38 0.02
  else
    echo "no CO2_1"
  fi
fi

# 2HYDRASCOUT_1
if should_process "2HYDRASCOUT_1" "$@"; then
  DEV_ID=`get_device_id 2HYDRASCOUT_1`
  
  if [[ -n "$DEV_ID" ]]; then
    push_value temperatureSensor_0 20.0
    push_value temperatureSensor_2 16.0
    push_value temperatureSensor_5 20.6
    push_value temperatureSensor_10 21.4    
    push_value analogInput_6 3.01 0.02
  else
    echo "no 2HYDRASCOUT_1"
  fi
fi

# 4HYDRASCOUT_2 
if should_process "4HYDRASCOUT_2" "$@"; then
  DEV_ID=`get_device_id 4HYDRASCOUT_2`
  
  if [[ -n "$DEV_ID" ]]; then
    push_value temperatureSensor_0 20.0
    push_value temperatureSensor_2 16.0
    push_value temperatureSensor_13 16.0
    push_value temperatureSensor_14 15.0    
    push_value temperatureSensor_5 20.6
    push_value temperatureSensor_10 21.4
    push_value temperatureSensor_11 21.4
    push_value temperatureSensor_12 21.8        
    push_value analogInput_6 3.12 0.02
  else
    echo "no 4HYDRASCOUT_2"
  fi
fi

# LoRaCAM_AI_DEV_2DAA – CRAN encoding – 2026-12-12-16-10-58-palmtree-128x128-gray-pkt.txt
# > ./JPEGencoding -M 80 -Q 20 -P F8 palmtree-128x128-gray.bmp 2> `date +"%Y-%m-%d-%H-%M-%S"`-palmtree-128x128-gray-pkt.txt
if should_process "LoRaCAM_AI_DEV_2DAA" "$@"; then
  DEV_ID=`get_device_id LoRaCAM_AI_DEV_2DAA`
  
  if [[ -n "$DEV_ID" ]]; then
    push_image /home/pi/scripts/loracam-ai/tools/2026-12-12-16-10-58-palmtree-128x128-gray-pkt.txt
  else
    echo "no LoRaCAM_AI_DEV_2DAA"
  fi
fi

# LoRaCAM_AI_STATS_2EAA – CRAN encoding
if should_process "LoRaCAM_AI_STATS_2EAA" "$@"; then
  DEV_ID=`get_device_id LoRaCAM_AI_STATS_2EAA`
  
  if [[ -n "$DEV_ID" ]]; then
    push_value analogOutput_10 14
    push_value analogOutput_11 1.021
    push_value analogOutput_12 0.21
    push_value analogOutput_13 86
  else
    echo "no LoRaCAM_AI_STATS_2EAA"
  fi
fi

# LoRaCAM_AI_DEV_2DAB – SSDV encoding – 2026-12-07-14-50-02-esp32s3sense128x128-pkt.txt
# > ./ssdv -e -n -c LORACM -i 0 -q 4 -l 100 -p FC esp32s3sense128x128.jpg esp32s3sense128x128.ssdv 2> >(grep "5567" > `date +"%Y-%m-%d-%H-%M-%S"`-esp32s3sense128x128-pkt.txt)
if should_process "LoRaCAM_AI_DEV_2DAB" "$@"; then
  DEV_ID=`get_device_id LoRaCAM_AI_DEV_2DAB`
  
  if [[ -n "$DEV_ID" ]]; then
    push_image /home/pi/scripts/loracam-ai/tools/2026-12-07-14-50-02-esp32s3sense128x128-pkt.txt
  else
    echo "no LoRaCAM_AI_DEV_2DAB"
  fi
fi

# LoRaCAM_AI_STATS_2EAB – SSDV encoding –– esp32s3sense128x128.ssdv
if should_process "LoRaCAM_AI_STATS_2EAB" "$@"; then
  DEV_ID=`get_device_id LoRaCAM_AI_STATS_2EAB`
  
  if [[ -n "$DEV_ID" ]]; then
    push_value analogOutput_10 20
    push_value analogOutput_11 2.000
    push_value analogOutput_12 0.21
    push_value analogOutput_13 67
  else
    echo "no LoRaCAM_AI_STATS_2EAB"
  fi
fi

return 0
}

cd /home/pi/scripts || exit 1

while true; do
  START=$SECONDS
  if [[ $PERIOD -gt 0 ]]; then echo "--- `date +"%Y-%m-%d %H:%M:%S"`"; fi

  if push_devices "${DEVICE_NAMES[@]}"; then
    if ! $FOUND_NAME; then
      echo "no example values in this script for ${DEVICE_NAMES[*]}"
      exit 1
    fi
    FIRST_ROUND=false
  elif [[ $PERIOD -eq 0 ]]; then
    exit 1
  fi

  if [[ $PERIOD -eq 0 ]]; then break; fi

  # the time taken to push the values is part of the period
  WAIT=$((PERIOD - (SECONDS - START)))
  if [[ $WAIT -gt 0 ]]; then sleep $WAIT; fi
done
