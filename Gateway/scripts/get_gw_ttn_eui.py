#!/usr/bin/env python3
from pathlib import Path
import sys

GATEWAY_EUI_NICS = ["eth0", "wlan0", "usb0"]

GATEWAY_EUI = None

for nic in GATEWAY_EUI_NICS:
    interface_path = Path("/sys/class/net") / nic

    if interface_path.exists():
        mac_address = (interface_path / "address").read_text().strip()

        if mac_address and mac_address != "00:00:00:00:00:00":
            mac = mac_address.replace(":", "").upper()

            # Insert FFFE in the middle of the MAC address
            GATEWAY_EUI = mac[:6] + "FFFE" + mac[6:]
            break

if GATEWAY_EUI is None:
    print("ERROR: No network interface found. Cannot set gateway ID.", file=sys.stderr)
    sys.exit(1)

WAZIGATE_ID = f"wgw_{GATEWAY_EUI.lower()}_mqttbridge"

print(WAZIGATE_ID)