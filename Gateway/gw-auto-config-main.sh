#!/bin/bash

# Wait for WaziGate to be started
# Is service active? = active and is wazigate-system docker container is healthy 
#SYSTEM_STATUS="unhealthy"
#while [ "$(systemctl is-active wazigate)" != "active" ] && [ "$(SYSTEM_STATUS)" != "healthy" ];
#do
#  SYSTEM_STATUS=`docker inspect -f {{.State.Health.Status}} waziup.wazigate-system`
#  sleep 5
#done

# Wait for starting
#EDGE_STATUS=`docker inspect -f {{.State.Health.Status}} waziup.wazigate-system`
#
#while [ "$EDGE_STATUS" != "healthy" ]
#do
#  echo -n "."
#  sleep 5
#  EDGE_STATUS=`docker inspect -f {{.State.Health.Status}} waziup.wazigate-system`
#done

LOG=/boot/gw-auto-config.log
REBOOT_NEEDED=10

# All the work is done in main(). Just use echo: everything that main() and the
# scripts it calls write, error messages included, is sent to the log at the end of this file
main() {
	cd /home/pi/
	date
	echo "Running customized gateway auto-configuration script"

	wget -q --spider http://google.com

	if [ $? -eq 0 ]; then
	        echo "Online"
	        echo "Set time to RTC"
	        hwclock -w
	else
	        echo "Offline"
	        echo "Get time from RTC"
	        hwclock -s
	        # the date at the top of the log may be wrong when offline
	        date
	fi

	if [ -f /boot/gateway.zip ]
	then
		echo "detected /boot/gateway.zip: unzipping new files to /home/pi"
		#TODO: existing files will be overwritten. Deleted files in new archive will still exist in old distrib
		unzip -oq /boot/gateway.zip
		echo "setting ownership to pi:pi"
		chown -R pi:pi .
		echo "restoring execute permission to .sh scripts"
		find . -name "*.sh" -exec chmod +x {} \;
		echo "renaming /boot/gateway.zip to /boot/gateway.zip.done"
		mv /boot/gateway.zip /boot/gateway.zip.done 
	fi

	echo "Set crontab from /home/pi/scripts/crontab.pi"
	crontab -u pi /home/pi/scripts/crontab.pi
	crontab -u pi -l

	if [ -f /boot/gw-auto-config.done ]
	then
		echo "detected previous auto-configuration – skip"
		echo "delete /boot/gw-auto-config.done to restart auto-configuration"
		echo "-----------------------------------------------------------------------"
	else

		echo "Looking for frequency band"
		if [ -f /boot/gw-band.txt ]
		then
			cd /home/pi/scripts	
			BAND=`cat /boot/gw-band.txt`
			echo "Configuring for $BAND"
			./config_band.sh $BAND < ./test_input_no.txt
			echo "auto-configuration for frequency band done" >> /boot/gw-auto-config.done	
			REBOOT="yes"
		else
			echo "keep default frequency band"
		fi

		echo "Looking for /boot/gw-auto-config.sh"
		if [ -f /boot/gw-auto-config.sh ]
		then
			echo "/boot/gw-auto-config.sh found"
			echo "running /boot auto-configuration script"
			/boot/gw-auto-config.sh
		
			echo "auto-configuration for device/sensor done" >> /boot/gw-auto-config.done
		else
			echo "no /boot/gw-auto-config.sh found"
			echo "nothing to be done in addition to the default configuration"
		fi
		
		if [ "$REBOOT" = "yes" ]
		then
			# the script can be launched from a terminal, i.e. sudo /home/pi/gw-auto-config.sh
			# it is possible to bypass the reboot by providing an argument
			# sudo /home/pi/gw-auto-config.sh no-reboot
			if [ $# -eq 0 ]
			then
				echo "Gateway will reboot to take auto-config into account"
				echo "next log will show detected previous auto-configuration – skip"
				echo "-----------------------------------------------------------------------"
				# the reboot itself is done at the end of this file, once the log is written
				return $REBOOT_NEEDED
			else
				echo "should reboot here but script is forced to not reboot"	
			fi
		fi
		echo "-----------------------------------------------------------------------"
	fi

	return 0
}

# curl shows a progress table when its output is not a terminal: keep only its errors in the log
export CURL_HOME=`mktemp -d`
printf 'silent\nshow-error\n' > $CURL_HOME/.curlrc

# tee writes to the log file, and also to the terminal when the script is launched by hand
# or to the systemd journal at boot: journalctl -u gw-auto-config-service
main "$@" 2>&1 | tee -a $LOG
STATUS=${PIPESTATUS[0]}

rm -rf $CURL_HOME

# make sure that the log is really on the SD card
sync

if [ $STATUS -eq $REBOOT_NEEDED ]
then
	reboot
fi
