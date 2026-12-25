#!/bin/bash
# SPDX-License-Identifier: MIT
# Built-in cameras of Intel IPU6 Surface devices on Ubuntu/Debian with the
# linux-surface kernel. Run: sudo ./install.sh     Undo: sudo ./uninstall.sh
# With the infrared camera for face recognition: sudo ./install.sh --infrared
set -euo pipefail

VERSION=0.1.0
PREFIX=/opt/surface-camera
LIBCAMERA_URL=https://git.libcamera.org/libcamera/libcamera.git
LIBCAMERA_TAG=v0.8.0
LIBCAMERA_COMMIT=df8e348d64b4932a0676256ed24f0da3ee9438bc
LOOP_URL=http://archive.ubuntu.com/ubuntu/pool/universe/v/v4l2loopback
LOOP_SRC=v4l2loopback_0.15.3.orig.tar.gz
LOOP_SRC_SHA=778c02e5b2138941dcce0e116defe190efb545821720f38c1f40f208eefa3964
LOOP_DEB=v4l2loopback_0.15.3-1ubuntu2.debian.tar.xz
LOOP_DEB_SHA=a82befe8e449f8fe80d02efcba0f70e7e0dd52030f206280d1ce30902d35c15c
PIPEWIRE=1.0.5    # the version of Ubuntu 24.04, needs a fix for camera apps
PIPEWIRE_URL=http://archive.ubuntu.com/ubuntu/pool/main/p/pipewire/pipewire_1.0.5.orig.tar.bz2
PIPEWIRE_SHA=d5e5f3d0b8460e5711c1571c500156fd61768ba55a062eaeb94356abdb955a56
KERNEL_RAW=https://raw.githubusercontent.com/linux-surface/kernel
HERE="$(cd "$(dirname "$0")" && pwd)"

step() { printf '\n\033[1m[%s] %s\033[0m\n' "$1" "$2"; }
die() { printf '\nStopped: %s\n' "$*" >&2; exit 1; }

BUILD_ONLY=0; FILES_ONLY=0; INFRARED=0
for arg in "$@"; do
	case "$arg" in
		--infrared) INFRARED=1;;        # also the infrared camera (experimental)
		--build-only) BUILD_ONLY=1;;    # for testing: changes nothing but packages
		--files-only) FILES_ONLY=1;;    # update service and settings, keep the built drivers and libcamera
		*) die "unknown option: $arg";;
	esac
done

[ "$(id -u)" = 0 ] || die "please run: sudo ./install.sh"
command -v apt-get >/dev/null || die "this installer needs Ubuntu, Debian or a relative of them"
[ "$(uname -m)" = x86_64 ] || die "only for Intel Surface devices"

install_scripts() { # target directory
	# Mains frequency for the flicker filter: 60 Hz in the Americas and a few other places, else 50 Hz
	case "$(cat /etc/timezone 2>/dev/null || true)" in America/*|US/*|Canada/*|Asia/Seoul|Asia/Taipei|Asia/Manila|Asia/Riyadh) FLICKER=8333;; *) FLICKER=10000;; esac
	for t in "$HERE"/tuning/*.yaml; do
		sed "s/@FLICKER@/$FLICKER/" "$t" > "$1/share/libcamera/ipa/softisp/$(basename "$t")"
	done
	install -m 0755 "$HERE/files/surface-camera-relay" "$1/bin/surface-camera-relay"
}
install_system_files() {
	F="$HERE/files"
	[ $FILES_ONLY = 0 ] || [ ! -e /etc/systemd/system/surface-infrared.service ] || INFRARED=1
	IR=""; [ $INFRARED = 0 ] || IR=-infrared
	install -D -m 0644 "$F/72-surface-camera.rules" /etc/udev/rules.d/72-surface-camera.rules
	install -D -m 0644 "$F/modprobe$IR.conf" /etc/modprobe.d/surface-camera.conf
	install -D -m 0644 "$F/modules-load$IR.conf" /etc/modules-load.d/surface-camera.conf
	install -D -m 0644 "$F/surface-camera.service" /etc/systemd/system/surface-camera.service
	[ -e /etc/surface-camera.conf ] || install -D -m 0644 "$F/surface-camera.conf" /etc/surface-camera.conf
	if [ -e "$PREFIX/lib/pipewire-fix/libgstpipewire.so" ]; then
		install -D -m 0644 "$F/environment.conf" /etc/environment.d/60-surface-camera.conf
	else
		rm -f /etc/environment.d/60-surface-camera.conf
	fi
	if [ $INFRARED = 1 ]; then
		install -D -m 0644 "$F/surface-infrared.service" /etc/systemd/system/surface-infrared.service
		if wireplumber --version 2>/dev/null | grep -q 'libwireplumber 0\.4'; then
			install -D -m 0644 "$F/wireplumber-infrared.lua" /etc/wireplumber/main.lua.d/51-surface-infrared.lua
		else
			install -D -m 0644 "$F/wireplumber-infrared.conf" /etc/wireplumber/wireplumber.conf.d/51-surface-infrared.conf
		fi
	else
		systemctl disable --now surface-infrared 2>/dev/null || true
		rm -f /etc/systemd/system/surface-infrared.service /etc/wireplumber/{main.lua.d/51-surface-infrared.lua,wireplumber.conf.d/51-surface-infrared.conf}
	fi
	udevadm control --reload
	systemctl daemon-reload
	systemctl enable surface-camera
	[ $INFRARED = 0 ] || systemctl enable surface-infrared
}

if [ $FILES_ONLY = 1 ]; then
	[ -x "$PREFIX/bin/cam" ] || die "not installed yet, please run sudo ./install.sh"
	install_scripts "$PREFIX"
	install_system_files
	systemctl restart surface-camera || { journalctl -u surface-camera -n 20 --no-pager -o cat; die "the webcam service does not start"; }
	echo "Updated, the webcams are ready."
	exit 0
fi

step 1/6 "Checking the device and the kernel"
if [ $BUILD_ONLY = 0 ]; then
	grep -qi surface /sys/class/dmi/id/product_name || die "this is not a Surface"
	[ -e /sys/bus/pci/drivers/intel-ipu6 ] || die "no Intel IPU6 camera controller found (Surface Pro 8, 9 and similar)"
	for id in OVTI5693 OVTID858; do
		[ -e "/sys/bus/acpi/devices/$id:00" ] || echo "Note: camera sensor $id not found, it will be skipped."
	done
fi
KVER="${KVER:-$(uname -r)}"
case "$KVER" in *surface*) ;; *) die "please start the linux-surface kernel first (running: $KVER), see https://github.com/linux-surface/linux-surface";; esac
SERIES="$(echo "$KVER" | cut -d. -f1,2)"
KDIR="/lib/modules/$KVER/build"
if [ ! -d "$KDIR" ]; then apt-get install -y linux-headers-surface; fi
[ -d "$KDIR" ] || die "the kernel headers for $KVER are missing (package linux-headers-surface)"
GCC="$(sed -n 's/^CONFIG_GCC_VERSION=\([0-9]*\)[0-9]\{4\}$/gcc-\1/p' "$KDIR/.config")"
echo "Kernel $KVER, compiler $GCC"

step 2/6 "Installing build tools"
apt-get install -y --no-install-recommends dkms "$GCC" git curl ca-certificates patch xz-utils make g++ meson ninja-build \
	pkg-config openssl python3-jinja2 python3-yaml python3-ply python3-gi python3-numpy v4l-utils gir1.2-gstreamer-1.0 gir1.2-gst-plugins-base-1.0 \
	gstreamer1.0-plugins-base gstreamer1.0-plugins-good libyaml-dev libgnutls28-dev libudev-dev libevent-dev \
	libegl-dev libgles-dev libdrm-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev

WORK="$(mktemp -d /var/tmp/surface-camera.XXXXXX)"
trap 'rm -rf "${WORK:?}"' EXIT
# Downloads and builds do not need root
if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != root ]; then
	chown "$SUDO_USER" "$WORK"
	as() { sudo -u "$SUDO_USER" -H "$@"; }
else
	as() { "$@"; }
fi

step 3/6 "Camera drivers for kernel $SERIES"
SRC="$WORK/kernel"; MOD="$WORK/module"
as mkdir -p "$MOD"
SOURCES="$(echo drivers/media/i2c/{ov5693,ov13858,dw9719}.c drivers/media/pci/intel/ipu-bridge.c)"
INT3472=drivers/platform/x86/intel/int3472
if [ $INFRARED = 1 ]; then
	SOURCES="$SOURCES $(echo $INT3472/{discrete,discrete_quirks,clk_and_regulator,led}.c) $(echo drivers/media/i2c/{Kconfig,Makefile})"
fi
for f in $SOURCES; do
	as mkdir -p "$SRC/$(dirname "$f")"
	as curl -fsSL --retry 3 -o "$SRC/$f" "$KERNEL_RAW/v$SERIES-surface/$f" || die "no driver sources for kernel $SERIES"
done
as cp -r "$HERE/patches" "$WORK/patches"
PATCHES="$(echo "$WORK"/patches/kernel/*.patch)"
[ $INFRARED = 0 ] || PATCHES="$PATCHES $(echo "$WORK"/patches/kernel-infrared/*.patch)"
for p in $PATCHES; do
	if as patch -d "$SRC" -p1 -s -f --dry-run < "$p" >/dev/null; then
		as patch -d "$SRC" -p1 -s -f --no-backup-if-mismatch < "$p"
	elif as patch -d "$SRC" -p1 -s -f -R --dry-run < "$p" >/dev/null; then
		echo "Already in this kernel: $(basename "$p")"
	else
		die "$(basename "$p") does not fit kernel $SERIES yet. Nothing was changed."
	fi
done
as mkdir -p "$WORK/loop"
as curl -fsSL --retry 3 -o "$WORK/loop/$LOOP_SRC" "$LOOP_URL/$LOOP_SRC"
as curl -fsSL --retry 3 -o "$WORK/loop/$LOOP_DEB" "$LOOP_URL/$LOOP_DEB"
printf '%s  %s\n' "$LOOP_SRC_SHA" "$WORK/loop/$LOOP_SRC" "$LOOP_DEB_SHA" "$WORK/loop/$LOOP_DEB" | sha256sum -c --quiet
as tar -C "$WORK/loop" -xzf "$WORK/loop/$LOOP_SRC"
as tar -C "$WORK/loop" -xJf "$WORK/loop/$LOOP_DEB"
LOOP="$(echo "$WORK"/loop/v4l2loopback-*/)"
while read -r p; do as patch -d "$LOOP" -p1 -s < "$WORK/loop/debian/patches/$p"; done < "$WORK/loop/debian/patches/series"
as cp "$SRC"/drivers/media/i2c/*.c "$SRC"/drivers/media/pci/intel/ipu-bridge.c "$LOOP"/v4l2loopback{.c,.h,_formats.h} "$MOD/"
MODULES="ov5693 ov13858 dw9719 ipu-bridge v4l2loopback"
if [ $INFRARED = 1 ]; then
	as cp "$SRC"/drivers/media/i2c/vd55g0_patches.h "$SRC/$INT3472"/*.c "$MOD/"
	MODULES="$MODULES vd55g0 intel_skl_int3472_discrete"
fi
as tee "$MOD/Makefile" >/dev/null <<EOF
obj-m := $(printf '%s.o ' $MODULES)
intel_skl_int3472_discrete-y := discrete.o discrete_quirks.o clk_and_regulator.o led.o
EOF
{
	echo "PACKAGE_NAME=\"surface-camera\""
	echo "PACKAGE_VERSION=\"$VERSION\""
	echo "MAKE[0]=\"make -C \${kernel_source_dir} M=\${dkms_tree}/surface-camera/$VERSION/build CC=$GCC modules\""
	echo "CLEAN=\"true\""
	i=0
	for m in $MODULES; do
		echo "BUILT_MODULE_NAME[$i]=\"$m\""
		echo "DEST_MODULE_LOCATION[$i]=\"/updates/dkms\""
		i=$((i + 1))
	done
	echo "BUILD_EXCLUSIVE_KERNEL=\"^${SERIES/./\\.}\\..*surface\""
	echo "AUTOINSTALL=\"yes\""
} | as tee "$MOD/dkms.conf" >/dev/null
as cp -r "$MOD" "$WORK/module-test"
as make -s -C "$KDIR" M="$WORK/module-test" CC="$GCC" -j"$(nproc)" modules > "$WORK/make.log" 2>&1 ||
	{ tail -30 "$WORK/make.log"; die "the drivers do not build. Nothing was changed."; }
echo "Drivers built."

step 4/6 "Image processing (libcamera $LIBCAMERA_TAG), takes a few minutes"
LC="$WORK/libcamera"
as git -c advice.detachedHead=false clone -q --depth 1 -b "$LIBCAMERA_TAG" "$LIBCAMERA_URL" "$LC"
[ "$(as git -C "$LC" rev-parse HEAD)" = "$LIBCAMERA_COMMIT" ] || die "unexpected libcamera sources"
as git -C "$LC" apply "$WORK"/patches/libcamera/*.patch
as meson setup "$WORK/lcbuild" "$LC" --prefix="$PREFIX" --libdir=lib --sysconfdir=etc --buildtype=release --wrap-mode=nodownload \
	-Dpipelines=simple -Dipas=softisp -Dsoftisp-gpu=enabled -Dudev=enabled -Dcam=enabled -Dgstreamer=enabled \
	-Dqcam=disabled -Dv4l2=disabled -Dpycamera=disabled -Ddocumentation=disabled -Dtest=false \
	-Dlc-compliance=disabled -Dtracing=disabled -Dlibunwind=disabled -Dlibdw=disabled > "$WORK/meson.log" 2>&1 ||
	{ tail -30 "$WORK/meson.log"; die "libcamera cannot be configured. Nothing was changed."; }
as ninja -C "$WORK/lcbuild" > "$WORK/ninja.log" 2>&1 ||
	{ tail -30 "$WORK/ninja.log"; die "libcamera does not build. Nothing was changed."; }
DESTDIR="$WORK/stage" meson install -C "$WORK/lcbuild" --no-rebuild --quiet
STAGE="$WORK/stage$PREFIX"
rm -rf "${STAGE:?}/include" "${STAGE:?}/lib/pkgconfig"
install_scripts "$STAGE"
echo "libcamera built."
# PipeWire 1.0.5 lets camera apps crash when they switch cameras
if [ "$(dpkg-query -W -f='${source:Upstream-Version}' gstreamer1.0-pipewire 2>/dev/null)" = "$PIPEWIRE" ]; then
	as curl -fsSL --retry 3 -o "$WORK/pipewire.tar" "$PIPEWIRE_URL"
	echo "$PIPEWIRE_SHA  $WORK/pipewire.tar" | sha256sum -c --quiet
	as tar -C "$WORK" -xf "$WORK/pipewire.tar"
	PW="$WORK/pipewire-$PIPEWIRE"
	as patch -d "$PW" -p1 -s < "$WORK/patches/pipewire/0001-gst-copy-buffers-by-default.patch"
	as mkdir -p "$PW/gen/pipewire"
	sed 's/@PIPEWIRE_VERSION_MAJOR@/1/;s/@PIPEWIRE_VERSION_MINOR@/0/;s/@PIPEWIRE_VERSION_MICRO@/5/;s/@PIPEWIRE_API_VERSION@/0.3/' \
		"$PW/src/pipewire/version.h.in" | as tee "$PW/gen/pipewire/version.h" >/dev/null
	printf '#define %s\n' 'PACKAGE "pipewire"' 'PACKAGE_NAME "PipeWire"' 'PACKAGE_STRING "PipeWire 1.0.5"' \
		'PACKAGE_VERSION "1.0.5"' 'HAVE_GSTREAMER_DEVICE_PROVIDER 1' | as tee "$PW/gen/config.h" >/dev/null
	GST="gstreamer-1.0 gstreamer-base-1.0 gstreamer-video-1.0 gstreamer-audio-1.0 gstreamer-allocators-1.0"
	# shellcheck disable=SC2046,SC2086
	as gcc -O2 -shared -fPIC -fvisibility=hidden -D_GNU_SOURCE -DHAVE_CONFIG_H -I"$PW/gen" -I"$PW/src" -I"$PW/spa/include" \
		$(pkg-config --cflags $GST) "$PW"/src/gst/*.c -o "$PW/gen/libgstpipewire.so" -l:libpipewire-0.3.so.0 $(pkg-config --libs $GST) ||
		die "the PipeWire fix does not build. Nothing was changed."
	install -D -s -m 0644 "$PW/gen/libgstpipewire.so" "$STAGE/lib/pipewire-fix/libgstpipewire.so"
	echo "PipeWire fix built."
fi
[ $BUILD_ONLY = 0 ] || { find "$STAGE" -type f | sed "s|$WORK/stage||"; echo "Build test finished, nothing installed."; exit 0; }

step 5/6 "Installing"
systemctl disable --now surface-camera 2>/dev/null || true
for v in $(dkms status surface-camera 2>/dev/null | sed -n 's|^surface-camera/\([^,:]*\)[,:].*|\1|p' | sort -u); do
	dkms remove "surface-camera/$v" --all
done
rm -rf "/usr/src/surface-camera-$VERSION"
cp -r "$MOD" "/usr/src/surface-camera-$VERSION"
chown -R root:root "/usr/src/surface-camera-$VERSION"
dkms add "surface-camera/$VERSION"
dkms install "surface-camera/$VERSION" -k "$KVER" --force
rm -rf "${PREFIX:?}"
mkdir -p "$PREFIX"
cp -r "$STAGE/." "$PREFIX/"
chown -R root:root "$PREFIX"
install_system_files
# An update works right away, the first installation needs a restart
if grep -qs "Surface Front Camera" /sys/devices/virtual/video4linux/*/name; then systemctl start surface-camera || true; fi

step 6/6 "Checking"
for m in $MODULES; do
	case "$(modinfo -k "$KVER" -n "$m" 2>/dev/null)" in
		*/updates/dkms/*) echo "ok  $m";;
		*) die "the module $m was not installed correctly, please run sudo ./uninstall.sh and report this";;
	esac
done
if command -v mokutil >/dev/null && mokutil --sb-state 2>/dev/null | grep -q "SecureBoot enabled"; then
	echo
	echo "Secure Boot is on. The new drivers load only after their key is enrolled once:"
	echo "  sudo mokutil --import /var/lib/shim-signed/mok/MOK.der"
	echo "Choose a password, restart, then pick 'Enroll MOK' in the blue screen."
fi
echo
echo "Done. Please restart the computer. After that, apps offer"
echo "\"Surface Front Camera\" and \"Surface Back Camera\"."
if [ $INFRARED = 1 ]; then
	echo "The infrared camera is experimental. If a camera is missing after the restart,"
	echo "run sudo ./install.sh without --infrared and restart again."
fi
