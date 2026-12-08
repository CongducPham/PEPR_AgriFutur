#!/bin/bash

# usage: ./get_last_image_dat_on_gw_for_ha.sh 67b6fe8568f3190a22e91c6f
# basically reproduce the loracam-ai-service.sh script for a given LoRaCAM-AI device id

cd /home/pi/scripts/loracam-ai/tools/gw-images/
python ../../get_last_image_dat.py localhost $1 ..
DEVICE_NAME=`/home/pi/scripts/show_device_by_id.sh $1 name | tr -d '\"'`
LAST_DECODED_FILENAME=`cat LAST_DECODED_FILENAME.txt`
echo "copy $LAST_DECODED_FILENAME"
echo "to /opt/homeassistant/config/www/loracam-ai and as last-${DEVICE_NAME}-image"
sudo cp $LAST_DECODED_FILENAME /opt/homeassistant/config/www/loracam-ai/
sudo cp $LAST_DECODED_FILENAME /opt/homeassistant/config/www/loracam-ai/last-${DEVICE_NAME}-image
