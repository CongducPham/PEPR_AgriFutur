#!/bin/bash

# this script creates a ping device, i.e. PING-DEVICE and devAddr=26011DA0
# you can add a parameter to only test the parameter handling, nothing is created
# Ex: create_new_ping_device.sh --dry-run

DRY_RUN=false
POSITIONAL=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    *)
      POSITIONAL+=("$1")
      shift
      ;;
  esac
done

set -- "${POSITIONAL[@]}"

if $DRY_RUN; then
  echo "--> DRY RUN mode for testing"
fi

echo "--> Get token"
TOK=`curl -X POST "http://localhost/auth/token" -H  "accept: application/json" -H  "Content-Type: application/json" -d "{\"username\":\"admin\",\"password\":\"loragateway\"}" | tr -d '\"'`

#DATE=`date +"%Y-%m-%dT06:00:00.001Z"`
DATE=`date +"%Y-%m-%dT%H:%M:%S.%3N%:z"`

echo "--> Use date of $DATE" 
echo "--> Create new device"

if $DRY_RUN; then
DEVICE="64425c0068f31909357de7c8"
echo "--> DRY RUN: Creating device $DEVICE"
else
DEVICE=`curl -X POST "http://localhost/devices" -H "accept: application/json" -H "Authorization: Bearer $TOK" -H  "Content-Type: application/json" -d "{\"actuators\":[],\"name\":\"PING-DEVICE\",\"sensors\":[{\"id\":\"digitalOutput_10\",\"kind\":\"\",\"meta\":{\"xlppChan\":10,\"createdBy\":\"wazigate-lora\",\"kind\":\"increased by 1\"},\"name\":\"Sequence number\",\"quantity\":\"\",\"time\":\"$DATE\",\"unit\":\"\",\"value\":0}]}" | tr -d '\"'`
fi

echo $DEVICE > /home/pi/scripts/LAST_CREATED_DEVICE.txt
echo "device $DEVICE"
echo "		name: PING-DEVICE"
echo "		with Sequence number displaying increased by 1"
echo "		and initialized with 0 value"

echo "--> Make it LoRaWAN"
echo "		device id: 26011DA0"
if $DRY_RUN; then
  echo "--> DRY RUN: setting LoRaWAN for ABP"
else
  curl -X POST "http://localhost/devices/${DEVICE}/meta" -H "accept: application/json" -H "Authorization: Bearer $TOK" -H  "Content-Type: application/json" -d  "{\"codec\":\"application/x-xlpp\",\"lorawan\":{\"appSKey\":\"23158D3BBC31E6AF670D195B5AED5525\",\"devAddr\":\"26011DA0\",\"devEUI\":\"AA555A0026011DA0\",\"nwkSEncKey\":\"23158D3BBC31E6AF670D195B5AED5525\",\"profile\":\"WaziDev\"}}"
fi

#remove LAST_CREATED_DEVICE.txt
rm -f /home/pi/scripts/LAST_CREATED_DEVICE.txt