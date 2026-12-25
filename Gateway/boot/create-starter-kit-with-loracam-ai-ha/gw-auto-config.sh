#!/bin/bash

#normally executed as root

logger -t gw-auto-config "create-starter-kit-with-loracam-ai-ha"

echo "create-starter-kit-with-loracam-ai-ha"

cd /home/pi/scripts

if [ $# -eq 0 ]
then
#delete all devices, except gateway devices
echo "--> delete all devices"
/home/pi/scripts/delete_all_devices.sh
fi

echo "--> applying boot/create-starter-kit-demo-capacitive-watermark-st-ha"
cd /home/pi/boot/create-starter-kit-demo-capacitive-watermark-st-ha
./gw-auto-config.sh nodelete

echo "--> applying boot/create-2-loracam-ai"
cd /home/pi/boot/create-2-loracam-ai
./gw-auto-config.sh nodelete

echo "Done"
