#!/bin/bash

# Bash scripting cheatsheet https://devhints.io/bash

# Ex: backup_everything.sh
# this script backups all devices to sensor-backup folder, including their IIWA configuration
#
# if --to-usbdrive is provided, the scripts will try to copy backup files to USB drive
# normally USB drive is /dev/sda1, but the script looks for any unmounted mount point
# Ex: backup_everything.sh --to-usbdrive
#

TO_USBDRIVE=false

#LPP channels used by multi-probe devices, in probe/segment order
#soil temperature probes for 2soil_temp/3soil_temp
SOIL_TEMP_CH=(5 10 11)
#HydraScout segments 0..3 for 1hydrascout..4hydrascout
HYDRA_HUM_CH=(0 2 13 14)
HYDRA_TEMP_CH=(5 10 11 12)

POSITIONAL=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --to-usbdrive)
      TO_USBDRIVE=true
      shift
      ;;                  
    *)
      POSITIONAL+=("$1")
      shift
      ;;
  esac
done

set -- "${POSITIONAL[@]}"

cd /home/pi/sensor-backup

echo "removing sensor-backup.log file"
rm -rf sensor-backup.log

echo "------------------------------- " | tee -a sensor-backup.log
echo `date` | tee -a sensor-backup.log
echo "------------------------------- " | tee -a sensor-backup.log

echo "removing all split files" | tee -a sensor-backup.log
rm -rf *split*

TOK=`curl -X POST "http://localhost/auth/token" -H  "accept: application/json" -H  "Content-Type: application/json" -d "{\"username\":\"admin\",\"password\":\"loragateway\"}" | tr -d '\"'`

/home/pi/scripts/iiwa_rest.sh configs > backup_iiwa.json

DEVICES=`curl -X GET "http://localhost/devices" -H  "accept: application/json"`
NDEVICE=`echo $DEVICES | jq '. | length'`

(( NDEVICE-- ))

while [ $NDEVICE -gt 0 ]
do
  DEVICE=`echo $DEVICES | jq ".[${NDEVICE}].id"  | tr -d '\"'`
  # DEVICE=`curl -X GET "http://localhost/devices" -H  "accept: application/json" | jq ".[$NDEVICE].id" | tr -d '\"'`
  sizeDEVICE=${#DEVICE} 
  #we do not want to backup a gateway as it is also considered as a device
  if [ $sizeDEVICE -gt 16 ]; then
    DEVTYPE=`echo $DEVICES | jq ".[${NDEVICE}].sensors[0].meta.type"  | tr -d '\"'`
    DEVNAME=`echo $DEVICES | jq ".[${NDEVICE}].name"  | tr -d '\"'`
    
    DEVPROFILE=`curl -X GET "http://localhost/devices/$DEVICE/meta" | jq ".lorawan.profile"  | tr -d '\"'`
    
    if [ $DEVPROFILE == 'Other' ]; then
      DEVADDR=`curl -X GET "http://localhost/devices/$DEVICE/meta" | jq ".lorawan.devEUI"  | tr -d '\"'`
      #it is the device EUI used for OTAA device
      DISPLAYED_ADDR=${DEVADDR}
    else  
      DEVADDR=`curl -X GET "http://localhost/devices/$DEVICE/meta" | jq ".lorawan.devAddr"  | tr -d '\"'`
      
      if [ $DEVTYPE == 'loracam' ] ||  [ $DEVTYPE == 'loracam_stats' ]; then
        DISPLAYED_ADDR=${DEVADDR: -4}
      else
        if [ ${DEVADDR:0:6} == '26011D' ]; then
          #it is the default 3-byte prefix for ABP devices
          DISPLAYED_ADDR=${DEVADDR: -2}
        else
          #it is full custom 4-byte device address
          #can be an ABP device (commercial device)
          #or an ABP device after OTAA activation realized by another gateway (Chirpstack)
          DISPLAYED_ADDR=${DEVADDR}
        fi  
      fi      
    fi  
    
    SENSORS=""
    
    #you can add other type of devices if you are developing your own sensor devices
    #you can also customize the logical sensor list here to match your configuration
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
      # TODO: rain_gauge)
      # TODO: weather_station)
    esac
        
    if [[ -n "$SENSORS" ]]; then
    
      if [ $DEVTYPE == 'loracam' ]; then
        if [ ! -d "gw-images" ]; then
          echo "create gw-images folder"
          mkdir gw-images
        fi  
        echo "copy image files for $DEVNAME from /home/pi/scripts/loracam-ai/tools/gw-images"
        cp /home/pi/scripts/loracam-ai/tools/gw-images/*${DEVNAME}* gw-images
      fi
      
      if [ $DEVTYPE == 'loracam_stats' ]; then
        LINKED_DEVADDR=`echo $DEVICES | jq ".[${NDEVICE}].sensors[0].meta.kind"  | tr -d '\"'`
        LINKED_DEVADDRSHORT=${LINKED_DEVADDR: -4}
        echo "backup $DEVTYPE device $DEVICE named $DEVNAME address ${DISPLAYED_ADDR^^} linked ${LINKED_DEVADDRSHORT^^}" | tee -a sensor-backup.log
      else
        if [ $DEVPROFILE == 'Other' ]; then
          echo "backup $DEVTYPE device $DEVICE named $DEVNAME devEUI ${DISPLAYED_ADDR^^}" | tee -a sensor-backup.log
        else  
          echo "backup $DEVTYPE device $DEVICE named $DEVNAME address ${DISPLAYED_ADDR^^}" | tee -a sensor-backup.log    
        fi 
      fi  
      echo "--> $SENSORS" >> sensor-backup.log     
      /home/pi/scripts/backup_device_sensor_values.sh $DEVICE $DEVTYPE $SENSORS
    else
      echo "no current scheme for $DEVTYPE $DEVICE $DEVNAME ${DISPLAYED_ADDR^^}" | tee -a sensor-backup.log 
    fi
  fi      
  (( NDEVICE-- ))
done

#Ex: backup_everything.sh --to-usbdrive
if $TO_USBDRIVE; then
	MOUNTPOINT=`sudo blkid -o list | grep "not mounted" | awk -F'[ ]' '{print $1}'`
	echo "mounting USB drive to /media for pi user" | tee -a sensor-backup.log
	sudo mount -o uid=1000,gid=1000 $MOUNTPOINT /media
	MOUNT_RET_CODE=$?
	echo "mount return code is $MOUNT_RET_CODE" | tee -a sensor-backup.log
	if [ $MOUNT_RET_CODE -eq 0 ]
	then
		sleep 1

		NDEVICE=`echo $DEVICES | jq '. | length'`
		(( NDEVICE-- ))
		while [ $NDEVICE -gt 0 ]
		do
		  DEVICE=`echo $DEVICES | jq ".[${NDEVICE}].id"  | tr -d '\"'`
		  sizeDEVICE=${#DEVICE} 
		  #we do not want to backup a gateway as it is also considered as a device
		  if [ $sizeDEVICE -gt 16 ]
		  then
			echo "copy device $DEVICE backup file to USB drive" | tee -a sensor-backup.log
			cp $DEVICE* /media
		  fi      
		  (( NDEVICE-- ))
		done
		echo "unmounting USB drive at /media" | tee -a sensor-backup.log
	else
		echo "could not mount $MOUNTPOINT to /media" | tee -a sensor-backup.log
		echo "trying to umount" | tee -a sensor-backup.log
	fi
	cp sensor-backup.log /media/
	cp backup_iiwa.json /media/
	sudo umount /media	
fi