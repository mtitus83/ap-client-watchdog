#!/bin/bash

INTERFACE="wlan0"
CHECK_INTERVAL=10
MAX_IDLE=120

idle=0

sleep 30

while true; do

    mode=$(iw dev $INTERFACE info | grep type | awk '{print $2}')

    if [ "$mode" != "AP" ]; then
        echo "Not in hotspot mode, skipping watchdog"
        sleep 60
        continue
    fi

    clients=$(iw dev $INTERFACE station dump | grep -c Station)

    if [ "$clients" -gt 0 ]; then
        idle=0
        echo "Clients connected: $clients"
    else
        idle=$((idle + CHECK_INTERVAL))
        echo "No clients for $idle seconds"
    fi

    if [ "$idle" -ge "$MAX_IDLE" ]; then
        echo "No clients for 5 minutes, shutting down"
        shutdown -h now
        exit
    fi

    sleep $CHECK_INTERVAL

done
