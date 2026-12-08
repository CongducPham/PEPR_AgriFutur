#!/bin/bash

# usage: ./push_loracam_example_image.sh 67b6fe8568f3190a22e91c6f 2026-12-07-14-50-02-esp32s3sense128x128-pkt.txt
# - reads an hexstring file where each line is the content of encoded image packet as sent by a LoRaCAM-AI device
# - the hexstring file can be produced by
# 	- ./JPEGencoding -M 80 -Q 20 -P F8 desert-128x128-gray.bmp  2> `date +"%Y-%m-%d-%H-%M-%S"`-desert-128x128-gray-pkt.txt
#		- ./ssdv -e -n -c LORACM -i 0 -q 4 -l 100 -p FC esp32s3sense128x128.jpg esp32s3sense128x128.ssdv 2> >(grep "5567" > `date +"%Y-%m-%d-%H-%M-%S"`-esp32s3sense128x128-pkt.txt)

while IFS= read -r line || [[ -n "$line" ]]; do
    echo "$line"
    /home/pi/scripts/push_sensor_test_value.sh $1 imagePkt "\"$line\""
done < "$2"