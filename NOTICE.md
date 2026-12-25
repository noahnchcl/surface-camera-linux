# Origin and licences

| Files | Licence | Origin |
|---|---|---|
| `install.sh`, `uninstall.sh`, `files/` | MIT ([LICENSE](LICENSE)) | this project; the webcam service follows `sp9-webcam-relay`, see below |
| `tuning/` | CC0-1.0 | this project; colours measured by ourselves with a chart, gain and lens ranges as measured by joonhoekim |
| `patches/kernel/0100-*` | GPL-2.0-only | this project, idea from [linux-surface/kernel#180](https://github.com/linux-surface/kernel/pull/180) by loisBreant |
| `patches/kernel/` (others) | GPL-2.0-only | [surface-pro-9-linux](https://github.com/joonhoekim/surface-pro-9-linux), commit `d3203cc`, unchanged, authors in each file |
| `patches/kernel-infrared/` | GPL-2.0 | same source, unchanged; `vd55g0` driver by STMicroelectronics, adapted by André Gilerson |
| `patches/libcamera/` | LGPL-2.1-or-later, parts BSD-2-Clause and CC0-1.0 | same source, unchanged. Its patches with values from the Windows drivers (0021 and those building on it) are left out. |
| `patches/libcamera/0034-*`, `0035-*` | LGPL-2.1-or-later | libcamera itself, commits `81244e73` and `8b48f906` (after v0.8.0) |
| `patches/pipewire/` | MIT | this project, changes the GStreamer plugin of [PipeWire](https://pipewire.org) (MIT) |

Licence texts: [LICENSES](LICENSES). Downloaded during installation, not contained here: driver sources of the
linux-surface kernel (GPL-2.0), libcamera (LGPL-2.1-or-later), v4l2loopback (GPL-2.0-or-later), PipeWire (MIT).

## sp9-webcam-relay

MIT License

Copyright (c) 2026 loisBreant

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
