---
description: "Wireless SWD for MCUViewer with the open-source ESP32-S3 NETWORK PROBE: firmware, Wi-Fi setup, probe discovery, high-speed sampling over Wi-Fi, SWO trace and flashing through its GDB server."
---
(NetworkProbeExample)=
# Wireless NETWORK PROBE

The NETWORK PROBE is an open-source wireless SWD probe for MCUViewer, available since MCUViewer v1.4.0. It runs on a small ESP32-S3 board, connects to the target's SWD pins and talks to MCUViewer over Wi-Fi. Use it wherever a USB cable to the target is a problem - a mobile robot, a drone or a power electronics circuit, where the probe also keeps the PC galvanically separated from the target.

The firmware is a port of [Black Magic Debug](https://codeberg.org/blackmagic-debug/blackmagic) optimized for fast RAM readout. Its sources and build instructions are in the official repository, [github.com/klonyyy/MCUViewer-probe](https://github.com/klonyyy/MCUViewer-probe) - report probe issues there. The probe serves two kinds of clients, one session at a time:

- **MCUViewer**, over TCP port `2023`. The probe connects to the target without halting it, reads and writes memory while the target runs and receives the SWO pin for the {ref}`TraceViewer`.
- **GDB**, over TCP port `2022` - the Black Magic Debug GDB server. Use it for flashing and debugging.

## Hardware

The reference board is the Waveshare ESP32-S3-Zero. Connect it to the target as follows:

| Signal | ESP32-S3 GPIO |
| --- | --- |
| SWDIO | 4 |
| SWCLK | 5 |
| SWO (optional, input) | 6 |
| nRST (optional, open-drain) | 10 |
| GND | any GND pin |

The probe is powered from the target - make sure your target's supply can take the additional current draw. The target has to run at 3.3 V and share its ground with the probe. The pins can be changed in the firmware configuration (`idf.py menuconfig`, sections `NETWORK PROBE SWD / Black Magic Debug port` and `NETWORK PROBE SWO`).

```{figure} ./images/NetworkProbeFront.jpg
:width: 500px
:alt: NETWORK PROBE built on a Waveshare ESP32-S3-Zero board with a ribbon cable to a 10-pin Cortex Debug connector
```

```{figure} ./images/NetworkProbeBack.jpg
:width: 500px
:alt: Back side of the NETWORK PROBE with the wires of the debug cable soldered to the ESP32-S3-Zero pads
```

## Firmware

The firmware is built with ESP-IDF v6.1. Connect the board over USB and run:

```
git clone https://github.com/klonyyy/MCUViewer-probe.git
cd MCUViewer-probe
git submodule update --init
idf.py build
idf.py -p <PORT> flash monitor
```

The boot log shows the probe's device id and, once it has joined a network, its IP address.

## Connecting the probe to Wi-Fi

Out of the box no network is saved on the probe, so it starts in setup mode:

1. It opens an access point named `network-probe-xxxxxx`, where `xxxxxx` is its device id - the last three bytes of its MAC address.
2. Join this network with a phone or a laptop. The setup page opens by itself; if it does not, open `http://192.168.4.1/`.
3. Pick your network, enter its password and, optionally, a hostname to use instead of the device id. Only 2.4 GHz networks work.
4. The page shows the result - the probe's IP address, or why joining failed, for example a wrong password. The access point closes a minute after the probe has joined the network.

The probe remembers up to five networks and at every boot joins the strongest one in range, so moving it between the lab and home needs no new setup. To forget all saved networks, hold the BOOT button for 3 s while the probe runs. While the setup access point is up, MCUViewer and GDB can also connect to the probe at `192.168.4.1`.

ESP-NOW support is on the way: a small USB dongle will reach the probe directly, with no Wi-Fi network needed - for example on a robot out in the field.

## Status LED

The RGB LED on the board shows what the probe is doing:

| LED | Meaning |
| --- | --- |
| blue, short blinks | joining the Wi-Fi network |
| purple, breathing | setup mode, the access point is up |
| green, slow breathing | on the network, no client connected |
| cyan | MCUViewer connected; it flickers evenly while streaming samples |
| orange | GDB session |
| one amber flash | samples or SWO bytes were dropped |
| one red flash | an access to the target failed, or no target answered |
| four red blinks | the target was lost, or joining a network from the setup page failed |
| white, fast blinks for 2 s | MCUViewer asked which probe this is |

## Var Viewer setup

Open `Options -> Acquisition` and select `NETWORK PROBE` as the `Debug probe`. When the window opens, MCUViewer searches the local networks for probes:

- `Probe` - the probes that answered the search, shown by hostname, address and port. A probe that already serves an MCUViewer is marked `(in use)` - connecting to it takes it over - and one that serves GDB `(GDB session)`. Hover over a probe to see its id and firmware version. Picking a probe fills in `Address` and `Port`.
- The lightbulb button blinks the white LED of the selected probe - handy when there are several probes around.
- The refresh button repeats the search.
- `Address` - host name or IP address of the probe, for example `network-probe-xxxxxx.local` or the IP address from the setup page or the boot log. The search does not reach a probe in another subnet - type its address here.
- `Port` - `2023` unless changed in the firmware.
- `SWD speed [kHz]` - SWD clock. Up to 8000 kHz is verified with a logic analyzer.
- `Keep connection` and `Wait for target` - as for the other probes, see {ref}`AcquisitionSettings`.

MCUViewer remembers the probe you picked by its id, so when the router gives the probe another IP address, the next search updates `Address` by itself. Typing the address by hand turns this off.

There is no `Mode` setting - the NETWORK PROBE always samples in high-speed mode. The probe reads the variables on its own, timestamps every sample with its own clock and streams the samples to MCUViewer, so Wi-Fi latency and jitter neither limit the sampling rate nor distort the time axis. The reachable rate depends on the SWD speed and on the number of variables. A single amber flash of the LED means samples were dropped - lower the sampling rate or remove some variables.

The {ref}`Recorder` works with the NETWORK PROBE as well. Writing variables works the same as with a wired probe.

## Trace Viewer setup

To use the {ref}`TraceViewer`, connect the target's SWO pin to GPIO 6. Switch to the `Trace Viewer` tab, open `Options -> Acquisition` and select `NETWORK PROBE` as the `Trace probe` - the `Probe`, `Address` and `Port` fields work as described above.

The probe receives SWO in NRZ (UART) encoding at up to 5 MBaud and passes the bytes on unchanged. MCUViewer sets up the target's trace unit over SWD, the same as with an ST-Link. The SWO clock is the core clock divided by `Trace prescaler` + 1 - pick a prescaler that keeps it at or below 5 MHz, for example at least 33 for a 170 MHz core. MCUViewer tells you when the prescaler is out of the range the probe can receive. Cortex-M0 and M0+ cores have no SWO output.

## Flashing

The probe serves one session at a time: while MCUViewer is connected, GDB connections are refused, and while a GDB session runs, MCUViewer reports that the probe is busy. The `Flash` button handles this by itself - MCUViewer releases the probe before it runs the flash command - so you can flash through the probe's GDB server. In `Options -> Flashing` set the command to:

```
arm-none-eabi-gdb -nx --batch -ex "target extended-remote network-probe-xxxxxx.local:2022" -ex "monitor swd_scan" -ex "attach 1" -ex "load" -ex "compare-sections" -ex "kill" {file}
```

where `{file}` is replaced with the firmware file (see {ref}`Flashing`) and `network-probe-xxxxxx.local` with your probe's host name or IP address. `arm-none-eabi-gdb` comes with the Arm GNU Toolchain.

To debug with GDB while `Keep connection` is checked, first disconnect MCUViewer from the probe with the `Connected` button in the top menu bar.

## Troubleshooting

- `No NETWORK PROBE answers at ...` - check that the probe is powered (green LED), on the same network as the PC and that the port is right. Guest Wi-Fi networks often block traffic between clients - use another network or the probe's setup access point.
- `Cannot resolve the NETWORK PROBE address` - the `.local` host name does not resolve on this network. Enter the IP address from the setup page or the boot log instead.
- The probe is not listed in `Probe` - it is in another subnet, or the network blocks broadcasts. Enter its address by hand.
- `The NETWORK PROBE is busy: a GDB session is using it` - end the GDB session and start again.
- `The NETWORK PROBE found no target` - check the SWD wiring, the target power and the common ground.
- `The NETWORK PROBE could not connect to the target` - lower the `SWD speed`.
- `The NETWORK PROBE speaks protocol version ...` - the probe firmware and MCUViewer do not match; update the one that is older.
