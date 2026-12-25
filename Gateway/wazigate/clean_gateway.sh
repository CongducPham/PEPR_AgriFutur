#!/bin/bash

echo "1. clean Home Assistant"
docker stop homeassistant
sudo rm -f /opt/homeassistant/config/home-assistant_v2.db*
sudo rm -f /opt/homeassistant/config/home-assistant.log*
echo "--> restarting Home Assistant"
docker start homeassistant

echo -n "--> waiting for Home Assistant on port 8123"
TRIES=0
until curl -s -o /dev/null --max-time 5 http://localhost:8123; do
  TRIES=$((TRIES + 1))
  if [ $TRIES -ge 60 ]; then
    echo
    echo "Home Assistant does not answer, check with: docker logs homeassistant"
    exit 1
  fi
  echo -n "."
  sleep 5
done
echo
echo "--> Home Assistant is ready"

echo "--> reset /opt/homeassistant/config/www/loracam-ai folder"
cd /opt/homeassistant/config/www/loracam-ai
sudo rm -f *
sudo cp /home/pi/homeassistant/www/loracam-ai/* .

echo "2. delete all devices"
cd /home/pi/scripts
./delete_all_devices.sh

echo "3. enable auto configuration on boot"
sudo rm /boot/gw-auto-config.done
sudo rm /boot/gw-auto-config.log

echo "4. clear history"
history -c

echo "5. now just shutdown the RPI with"
echo "sudo shutdown -h now"
#sudo poweroff
