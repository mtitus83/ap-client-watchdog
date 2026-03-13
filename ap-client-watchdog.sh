#!/bin/bash

AP_INTERFACE="wlan0"
HOTSPOT_NAME="stellarium"

CHECK_INTERVAL=10
MAX_IDLE=120

MAINT_SUBNET="10.220.29."

PORTS=(5432 8090 7624 10001)

idle=0

echo "Waiting for required ports before starting hotspot..."

while true; do
    all_open=true

    for port in "${PORTS[@]}"; do
        if ! ss -ltn | awk '{print $4}' | grep -q ":$port$"; then
            all_open=false
            break
        fi
    done

    if [ "$all_open" = true ]; then
        echo "All required ports are open."
        break
    fi

    sleep 2
done

echo "Starting hotspot $HOTSPOT_NAME"
nmcli connection up "$HOTSPOT_NAME"

sleep 5

echo "Hotspot active. Starting watchdog."

while true; do

    # Check Stellarium AP clients
    ap_clients=$(iw dev $AP_INTERFACE station dump | grep -c Station)

    if [ "$ap_clients" -gt 0 ]; then
        idle=0
        echo "Stellarium clients connected: $ap_clients"
        sleep $CHECK_INTERVAL
        continue
    fi

    # Check maintenance network activity
    maint_sessions=$(ss -tn state established | grep -c $MAINT_SUBNET)

    if [ "$maint_sessions" -gt 0 ]; then
        idle=0
        echo "Active maintenance connections detected: $maint_sessions"
        sleep $CHECK_INTERVAL
        continue
    fi

    idle=$((idle + CHECK_INTERVAL))
    echo "No activity detected for $idle seconds"

    if [ "$idle" -ge "$MAX_IDLE" ]; then
        echo "Idle timeout reached, shutting down"
        shutdown -h now
        exit
    fi

    sleep $CHECK_INTERVAL

done
