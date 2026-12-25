# surface-camera-linux

**Front- und Rückkamera von Intel-Surface-Geräten (IPU6) als normale Webcams unter Ubuntu.**

*[English instructions](README.md)*

> **Testphase (Beta).** Entwickelt auf einem einzigen Surface Pro 9 (Intel). Es werden zusätzliche
> Kernelmodule installiert. Nutzung auf eigene Gefahr, ohne Gewähr. Alles lässt sich mit einem Befehl wieder entfernen.

Linux erkennt die Kameras dieser Geräte zwar, Apps zeigen aber kein Bild. Dieser Installer richtet alles Fehlende ein:

- **Frontkamera (OV5693):** eine kleine Treiberkorrektur, ohne die kein Bild ankommt
- **Rückkamera (OV13858):** samt Fokusmotor, mit Autofokus
- **Bild:** aktuelle libcamera mit Belichtung, Weißabgleich und Rauschminderung auf dem Grafikchip
- **Zwei Webcams:** „Surface Front Camera“ und „Surface Back Camera“ für Browser, Teams, Videoanrufe und Kamera-Apps

Kamera und Kameralicht sind nur an, solange eine App sie benutzt.

## Voraussetzungen

- Surface mit Intel IPU6 und diesen beiden Sensoren. Getestet: Surface Pro 9 (Intel). Das Surface Pro 8 dürfte ähnlich sein, ist aber ungetestet.
- Ubuntu 24.04 (Debian und andere Ubuntu-Versionen sind ungetestet)
- der [linux-surface](https://github.com/linux-surface/linux-surface)-Kernel, Version 7.3, mit `linux-headers-surface`

## Installieren

```bash
git clone https://github.com/noahnchcl/surface-camera-linux.git
cd surface-camera-linux
sudo ./install.sh
```

Das dauert ein paar Minuten. Danach den Rechner neu starten und in der App eine der beiden Kameras auswählen.

Bei aktivem Secure Boot erklärt der Installer, wie der Schlüssel für die neuen Treiber eingetragen wird.

## Entfernen

```bash
sudo ./uninstall.sh
```

Danach neu starten. Nur die per `apt` installierten Bauwerkzeuge bleiben.

## Gut zu wissen

- Beide Kameras liefern 1920×1080 mit 30 Bildern pro Sekunde. Beide sollten dieselbe Größe behalten, sonst kann die GNOME-Kamera-App nicht zwischen ihnen wechseln.
- **Frontkamera bleibt schwarz?** Der Sensor kann sich aufhängen. Der Dienst schaltet ihn dann selbst aus und wieder ein. Hilft das nicht, den Rechner ganz herunterfahren (kein Neustart) und wieder einschalten.
- Beim Öffnen einer Kamera ist das Bild kurz schwarz, bis der Sensor läuft.
- Nach einem Update innerhalb derselben Kernelreihe (7.3.x) werden die Treiber automatisch neu gebaut. Bei einer neuen Reihe `sudo ./install.sh` erneut ausführen. Passen die Änderungen noch nicht, bricht er ab, bevor etwas verändert wird.
- Mit dem PipeWire 1.0.5 aus Ubuntu 24.04 kann die GNOME-Kamera-App beim Kamerawechsel abstürzen. Der Installer legt ein korrigiertes GStreamer-Plugin neben das Original (`/opt/surface-camera/lib/pipewire-fix`), eingeschaltet in `/etc/environment.d`.
- Bildgröße und Ausrichtung: `/etc/surface-camera.conf`, danach `sudo systemctl restart surface-camera`
- Etwas klappt nicht? `journalctl -b -u surface-camera` zeigt, was die Kameras tun.
- **Infrarotkamera (experimentell):** `sudo ./install.sh --infrared` richtet zusätzlich die Infrarotkamera VD55G0 des Surface Pro 9 als „Surface Infrared Camera“ (`/dev/video52`) ein, gedacht für die Gesichtserkennung mit Howdy. Fehlt nach dem Neustart eine Kamera, einfach ohne `--infrared` erneut installieren.

## Lizenz und Dank

Du darfst alles benutzen, verändern und weitergeben. Die Skripte stehen unter der [MIT-Lizenz](LICENSE). Die Treiberänderungen
bleiben unter der GPL-2.0, die libcamera-Änderungen unter der LGPL-2.1-or-later (Teile BSD-2-Clause und CC0). Siehe [NOTICE.md](NOTICE.md).

Das Projekt baut auf der Arbeit anderer auf, vor allem [joonhoekim](https://github.com/joonhoekim/surface-pro-9-linux) (Treiber- und
libcamera-Änderungen), [loisBreant](https://github.com/loisBreant/surface-pro-9-camera) (Frontkamera, Webcam-Dienst),
[linux-surface](https://github.com/linux-surface/linux-surface), [libcamera](https://libcamera.org) und
[v4l2loopback](https://github.com/v4l2loopback/v4l2loopback).

Enthält keine Dateien oder Werte aus Windows-Treibern. Kein Angebot von Microsoft, Intel oder OmniVision. Surface ist eine
Marke von Microsoft. Mit Hilfe von Claude (KI) erstellt.
