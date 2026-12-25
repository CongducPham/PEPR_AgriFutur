#!/bin/bash

#normally executed as root

logger -t gw-auto-config "create-1-loracam-ai"

echo "create-1-loracam-ai"

cd /home/pi/scripts

if [ $# -eq 0 ]
then
#delete all devices, except gateway devices
echo "--> delete all devices"
/home/pi/scripts/delete_all_devices.sh
fi

#create LoRaCAM-AI-DEV-2DAA device with address 26012DAA
#create LoRaCAM-AI-STATS-2EAA device with address 26012EAA, linked to LoRaCAM-AI-DEV-2DAA
#including integration into HA dashboard
echo "--> calling create_new_loracam.sh 2DAA 2EAA"
/home/pi/scripts/create_new_loracam.sh 2DAA 2EAA

echo "Done"
