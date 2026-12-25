#!/bin/bash
# SPDX-License-Identifier: MIT
# Removes everything that install.sh added, except the build tools from apt.
set -uo pipefail
[ "$(id -u)" = 0 ] || { echo "please run: sudo ./uninstall.sh"; exit 1; }
systemctl disable --now surface-camera surface-infrared 2>/dev/null
for v in $(dkms status surface-camera 2>/dev/null | sed -n 's|^surface-camera/\([^,:]*\)[,:].*|\1|p' | sort -u); do
	dkms remove "surface-camera/$v" --all
	rm -rf "/usr/src/surface-camera-${v:?}"
done
rm -f /etc/systemd/system/surface-camera.service /etc/systemd/system/surface-infrared.service /etc/udev/rules.d/72-surface-camera.rules \
	/etc/modprobe.d/surface-camera.conf /etc/modules-load.d/surface-camera.conf /etc/surface-camera.conf \
	/etc/environment.d/60-surface-camera.conf \
	/etc/wireplumber/main.lua.d/51-surface-infrared.lua /etc/wireplumber/wireplumber.conf.d/51-surface-infrared.conf
rm -rf /opt/surface-camera /var/cache/surface-camera /var/cache/private/surface-camera
udevadm control --reload
systemctl daemon-reload
echo "Removed. Please restart the computer to load the original drivers again."
