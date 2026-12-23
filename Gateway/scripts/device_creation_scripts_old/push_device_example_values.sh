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
# Ex: ./push_example_value_to_edit.sh CAPACITIVE_1 TENSIOMETER_1

if [[ $# -eq 0 ]]; then
    echo "Usage: $0 DEVICE_NAME [DEVICE_NAME ...]"
    exit 1
fi

should_process() {
    local device="$1"
    shift

    if [[ $# -eq 0 ]]; then
        return 0
    fi

    for arg in "$@"; do
        if [[ "$arg" == "$device" ]]; then
            return 0
        fi
    done

    return 1
}

cd /home/pi/scripts || exit 1

# CAPACITIVE_1
if should_process "CAPACITIVE_1" "$@"; then
  DEV_ID=`./show_device_by_name.sh CAPACITIVE_1 id | tr -d '\"'`
  
  if [[ -n "DEV_ID" ]]; then
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_0 215
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogInput_6 2.88
  else
    echo "no CAPACITIVE_1"
  fi
fi

# TENSIOMETER_1
if should_process "TENSIOMETER_1" "$@"; then
  DEV_ID=`./show_device_by_name.sh TENSIOMETER_1 id | tr -d '\"'`
  
  if [[ -n "$DEV_ID" ]]; then
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_0 11.7
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_1 166.5
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_5 14.6
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogInput_6 2.98
  else
    echo "no TENSIOMETER_1"
  fi
fi

# CO2_1
if should_process "CO2_1" "$@"; then
  DEV_ID=`./show_device_by_name.sh CO2_1 id | tr -d '\"'`
  
  if [[ -n "$DEV_ID" ]]; then
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_7 21.4
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_8 57.2
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_9 656.8
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogInput_6 4.38
  else
    echo "no CO2_1"
  fi
fi

# 2HYDRASCOUT_1
if should_process "2HYDRASCOUT_1" "$@"; then
  DEV_ID=`./show_device_by_name.sh 2HYDRASCOUT_1 id | tr -d '\"'`
  
  if [[ -n "$DEV_ID" ]]; then
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_0 20.0
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_2 16.0
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_5 20.6
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_10 21.4    
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogInput_6 3.01
  else
    echo "no 2HYDRASCOUT_1"
  fi
fi

# 4HYDRASCOUT_2 
if should_process "4HYDRASCOUT_2" "$@"; then
  DEV_ID=`./show_device_by_name.sh 4HYDRASCOUT_2 id | tr -d '\"'`
  
  if [[ -n "$DEV_ID" ]]; then
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_0 20.0
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_2 16.0
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_13 16.0
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_14 15.0    
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_5 20.6
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_10 21.4
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_11 21.4
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID temperatureSensor_12 21.8        
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogInput_6 3.12
  else
    echo "no 4HYDRASCOUT_2"
  fi
fi

# LoRaCAM_AI_DEV_2DAA – CRAN encoding – 2026-12-12-16-10-58-palmtree-128x128-gray-pkt.txt
# > ./JPEGencoding -M 80 -Q 20 -P F8 palmtree-128x128-gray.bmp 2> `date +"%Y-%m-%d-%H-%M-%S"`-palmtree-128x128-gray-pkt.txt
if should_process "LoRaCAM_AI_DEV_2DAA" "$@"; then
  DEV_ID=`./show_device_by_name.sh LoRaCAM_AI_DEV_2DAA id | tr -d '\"'`
  
  if [[ -n "$DEV_ID" ]]; then
    /home/pi/scripts/loracam-ai/push_loracam_example_image.sh $DEV_ID /home/pi/scripts/loracam-ai/tools/2026-12-12-16-10-58-palmtree-128x128-gray-pkt.txt
  else
    echo "no LoRaCAM_AI_DEV_2DAA"
  fi
fi

# LoRaCAM_AI_STATS_2EAA – CRAN encoding
if should_process "LoRaCAM_AI_STATS_2EAA" "$@"; then
  DEV_ID=`./show_device_by_name.sh LoRaCAM_AI_STATS_2EAA id | tr -d '\"'`
  
  if [[ -n "$DEV_ID" ]]; then
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogOutput_10 14
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogOutput_11 1.021
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogOutput_12 0.21
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogOutput_13 86
  else
    echo "no LoRaCAM_AI_STATS_2EAA"
  fi
fi

# LoRaCAM_AI_DEV_2DAB – SSDV encoding – 2026-12-07-14-50-02-esp32s3sense128x128-pkt.txt
# > ./ssdv -e -n -c LORACM -i 0 -q 4 -l 100 -p FC esp32s3sense128x128.jpg esp32s3sense128x128.ssdv 2> >(grep "5567" > `date +"%Y-%m-%d-%H-%M-%S"`-esp32s3sense128x128-pkt.txt)
if should_process "LoRaCAM_AI_DEV_2DAB" "$@"; then
  DEV_ID=`./show_device_by_name.sh LoRaCAM_AI_DEV_2DAB id | tr -d '\"'`
  
  if [[ -n "$DEV_ID" ]]; then
    /home/pi/scripts/loracam-ai/push_loracam_example_image.sh $DEV_ID /home/pi/scripts/loracam-ai/tools/2026-12-07-14-50-02-esp32s3sense128x128-pkt.txt
  else
    echo "no LoRaCAM_AI_DEV_2DAB"
  fi
fi

# LoRaCAM_AI_STATS_2EAB – SSDV encoding –– esp32s3sense128x128.ssdv
if should_process "LoRaCAM_AI_STATS_2EAB" "$@"; then
  DEV_ID=`./show_device_by_name.sh LoRaCAM_AI_STATS_2EAB id | tr -d '\"'`
  
  if [[ -n "DEV_ID" ]]; then
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogOutput_10 20
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogOutput_11 2.000
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogOutput_12 0.21
    /home/pi/scripts/push_sensor_test_value.sh $DEV_ID analogOutput_13 67
  else
    echo "no LoRaCAM_AI_STATS_2EAB"
  fi
fi




