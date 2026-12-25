# surface-camera-linux

**Front and rear camera of Intel Surface devices (IPU6) as normal webcams on Ubuntu.**

*[Deutsche Anleitung](README.de.md)*

> **Test phase (beta).** Developed on one Surface Pro 9 (Intel). It installs additional
> kernel modules. Use at your own risk, there is no warranty. Everything can be removed with one command.

On these devices Linux finds the cameras, but apps show no picture. This installer sets up everything that is missing:

- **Front camera (OV5693):** a small driver fix, without it no picture arrives
- **Rear camera (OV13858):** including its focus motor, with autofocus
- **Picture:** current libcamera with exposure, white balance and noise reduction on the graphics chip
- **Two webcams:** "Surface Front Camera" and "Surface Back Camera" for browsers, Teams, video calls and camera apps

The camera and its light are only on while an app uses it.

## Requirements

- Surface with Intel IPU6 and these two sensors. Tested: Surface Pro 9 (Intel). Surface Pro 8 should be similar, but is untested.
- Ubuntu 24.04 (Debian and other Ubuntu versions are untested)
- the [linux-surface](https://github.com/linux-surface/linux-surface) kernel, version 7.3, with `linux-headers-surface`

## Install

```bash
git clone https://github.com/noahnchcl/surface-camera-linux.git
cd surface-camera-linux
sudo ./install.sh
```

It takes a few minutes. Then restart the computer and pick one of the two cameras in your app.

With Secure Boot, the installer tells you how to enroll the key for the new drivers.

## Remove

```bash
sudo ./uninstall.sh
```

Then restart. Only the build tools installed with `apt` stay.

## Good to know

- Both cameras deliver 1920×1080 with 30 pictures per second. Keep the same size for both, otherwise GNOME Camera cannot switch between them.
- **Front camera stays black?** Its sensor can hang. The service switches it off and on by itself. If that does not help, shut the computer down completely (no restart) and start it again.
- When you open a camera, the picture is black for a moment until the sensor runs.
- After an update within the same kernel series (7.3.x) the drivers are rebuilt automatically. For a new series run `sudo ./install.sh` again. If the changes do not fit yet, it stops before changing anything.
- Ubuntu 24.04 ships PipeWire 1.0.5, with which GNOME Camera can crash when switching cameras. The installer adds a corrected GStreamer plugin next to the original (`/opt/surface-camera/lib/pipewire-fix`), enabled in `/etc/environment.d`.
- Picture size and orientation: `/etc/surface-camera.conf`, then `sudo systemctl restart surface-camera`
- Something is wrong? `journalctl -b -u surface-camera` shows what the cameras do.
- **Infrared camera (experimental):** `sudo ./install.sh --infrared` also sets up the VD55G0 infrared camera of the Surface Pro 9 as "Surface Infrared Camera" (`/dev/video52`), meant for face recognition with Howdy. If a camera is missing after the restart, install again without `--infrared`.

## What it changes

| Where | What |
|---|---|
| DKMS module `surface-camera` | `ov5693`, `ov13858`, `dw9719`, `ipu-bridge` with small changes, and `v4l2loopback` |
| `/opt/surface-camera` | libcamera and the webcam service, next to the libcamera of the system |
| `/etc/udev/rules.d/72-surface-camera.rules` | hides the 32 raw camera entries from apps |
| `/etc/modprobe.d`, `/etc/modules-load.d`, `/etc/surface-camera.conf` | settings of the two webcams |
| `surface-camera.service` | connects the cameras with the webcams, without root rights |

## Licence and thanks

You may use, change and share all of this. The scripts are under the [MIT licence](LICENSE). The driver patches keep the
GPL-2.0, the libcamera patches the LGPL-2.1-or-later (parts BSD-2-Clause and CC0). See [NOTICE.md](NOTICE.md).

This builds on the work of others, above all [joonhoekim](https://github.com/joonhoekim/surface-pro-9-linux) (driver and
libcamera patches), [loisBreant](https://github.com/loisBreant/surface-pro-9-camera) (front camera, webcam service),
[linux-surface](https://github.com/linux-surface/linux-surface), [libcamera](https://libcamera.org) and
[v4l2loopback](https://github.com/v4l2loopback/v4l2loopback).

Contains no files or values from Windows drivers. Not affiliated with Microsoft, Intel or OmniVision. Surface is a
trademark of Microsoft. Created with the help of Claude (AI).
