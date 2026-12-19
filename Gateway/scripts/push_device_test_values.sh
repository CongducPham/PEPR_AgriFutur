#!/bin/bash

# Ex: ./push_device_test_values.sh CAPACITIVE_1 215 -99 2.88
# push 3 sensor values to device named CAPACITIVE_1 (of type capacitive) 

if [ $# -eq 0 ]
  then
    echo "No arguments supplied"
    echo "Need the device name and a list of sensor values"
    echo "e.g. push_device_test_values.sh CAPACITIVE_1 215 -99 2.88"
    exit
fi

#LPP channels used by multi-probe devices, in probe/segment order
#soil temperature probes for 2soil_temp/3soil_temp
SOIL_TEMP_CH=(5 10 11)
#HydraScout segments 0..3 for 1hydrascout..4hydrascout
HYDRA_HUM_CH=(0 2 13 14)
HYDRA_TEMP_CH=(5 10 11 12)

DEVID=`/home/pi/scripts/show_device_by_name.sh ${1} id | tr -d '\"'`

#for testing
#DEVID="62c7c657127dbd00011540a6"

if [[ -n "$DEVID" ]]; then

  DEVTYPE=`/home/pi/scripts/show_device_by_name.sh ${1} sensors[0].meta.type | tr -d '\"'` 

  if [[ -n "$DEVTYPE" ]]; then
  
    #for testing
    #DEVTYPE="capacitive"
    #DEVTYPE="3soil_temp"
    
    SENSORS=""
    
    case $DEVTYPE in
      capacitive)
        SENSORS="temperatureSensor_0 temperatureSensor_5 analogInput_6"
        ;;
      tensiometer)
        SENSORS="temperatureSensor_0 temperatureSensor_1 temperatureSensor_5 analogInput_6"
        ;;
      2tensiometer)
        SENSORS="temperatureSensor_0 temperatureSensor_1 temperatureSensor_2 temperatureSensor_3 temperatureSensor_5 analogInput_6"
        ;;
      air_temp_hum)
        SENSORS="temperatureSensor_7 temperatureSensor_8 temperatureSensor_5 analogInput_6"
        ;;
      [23]soil_temp)
        #2soil_temp or 3soil_temp: the first N soil temperature channels
        N=${DEVTYPE:0:1}
        for ch in "${SOIL_TEMP_CH[@]:0:N}"; do SENSORS+="temperatureSensor_$ch "; done
        SENSORS+="analogInput_6"
        ;;
      [1-4]hydrascout)
        #1hydrascout to 4hydrascout: N humidity channels then N temperature channels
        N=${DEVTYPE:0:1}
        for ch in "${HYDRA_HUM_CH[@]:0:N}" "${HYDRA_TEMP_CH[@]:0:N}"; do SENSORS+="temperatureSensor_$ch "; done
        SENSORS+="analogInput_6"
        ;;
      co2)
        SENSORS="temperatureSensor_9 temperatureSensor_7 temperatureSensor_8 temperatureSensor_5 analogInput_6"
        ;;
      loracam)
        SENSORS="imagePkt"
        ;;
      loracam_stats)
        SENSORS="analogOutput_10 analogOutput_11 analogOutput_12 analogOutput_13"
        ;;
    esac
    
    if [[ -n "$SENSORS" ]]; then
    
      echo "push_device_test_values.sh: $1 found to be of type $DEVTYPE with id=$DEVID"
      shift
      echo "push_device_test_values.sh: #arguments is $#"
    
      arr=($SENSORS)
      num_values=${#arr[@]}
      
      if [[ $# -eq $num_values ]]; then
        for k in $SENSORS
        do
          if [[ $# -gt 0 ]]; then
            #for testing
            #echo "./push_sensor_test_value.sh $DEVID $k $1"
            /home/pi/scripts/push_sensor_test_value.sh $DEVID $k $1
            shift
          fi	
        done
      else
          echo "push_device_test_values.sh: Mismatch: expected $num_values, got $#"
      fi
    else
      echo "push_device_test_values.sh: sensor list for $1 cannot be determined, not supported device type?"
    fi      
  else
    echo "push_device_test_values.sh: device type for $1 cannot be determined"
  fi
else
  echo "push_device_test_values.sh: device id for $1 cannot be determined"
fi
