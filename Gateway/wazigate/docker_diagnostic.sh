#!/bin/bash

# containers: look for "Restarting" or an "Up" time of only seconds
sudo docker ps -a

# restart count per container
sudo docker inspect -f '{{.Name}} {{.RestartCount}}' $(sudo docker ps -aq)

# what Docker does during 30 seconds (should be nearly silent)
sudo timeout 30 docker events

# size of container logs
sudo sh -c 'du -h /var/lib/docker/containers/*/*-json.log'

# Docker's own errors
sudo journalctl -u docker -n 30 --no-pager

# processes running (R) or blocked on disk (D)
ps -eo state,pid,pcpu,comm | grep '^[RD]'

# log lines per container in the last minute
for c in $(sudo docker ps --format '{{.Names}}'); do echo "$(sudo docker logs --since 1m $c 2>&1 | wc -l) $c"; done | sort -rn

# where container logs go, and journal size
sudo docker inspect -f '{{.Name}} {{.HostConfig.LogConfig.Type}}' $(sudo docker ps -aq)
sudo journalctl --disk-usage

# who writes most to the journal
sudo journalctl --since "5 min ago" --no-pager | awk '{print $5}' | sed 's/\[.*//' | sort | uniq -c | sort -rn | head

# real CPU use over 10 seconds, with full commands
top -b -c -w 200 -n 2 -d 10 | awk '/^top/{n++} n==2' | head -25

# the last messages
sudo docker logs --tail 30 waziup.wazigate-lora.forwarders

# the most repeated messages
sudo docker logs --tail 5000 waziup.wazigate-lora.forwarders 2>&1 | sort | uniq -c | sort -rn | head

# which forwarder programs are running
sudo docker top waziup.wazigate-lora.forwarders
