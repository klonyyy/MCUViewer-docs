# Introduction 

MCUViewer is a non-intrusive GUI debugging tool for microcontrollers that allows quick visualization of variable values in real-time.
It works with STM32, RP2040 and other Arm Cortex-M microcontrollers through ST-Link, J-Link or OpenOCD-compatible probes, and with practically any MCU - for example TI C2000 - over a serial port. Besides plotting variables in the [Variable Viewer](#VariableViewer), it can display high-frequency SWO data in the [Trace Viewer](#TraceViewer) and capture very fast signals with the [Recorder](#Recorder). A [trigger](#Trigger) holds the plots around the event you are looking for, like on an oscilloscope.

```{figure} ./images/VariableViewer.mp4
:alt: MCUViewer Variable Viewer plotting microcontroller variables in real time - starting the acquisition, writing variables from the table, zooming, measuring with cursors and statistics
:width: 1000px
:align: center
```

## Downloads

MCUViewer can be downloaded from the [MCUViewer website](https://mcuviewer.com/#downloads).

## Supported Probes and MCUs

MCUViewer natively supports the following interfaces:
- ST-Link
- J-Link
- Network probe - wireless SWD probe connected over the local network, see {ref}`NetworkProbeSettings`
- OpenOCD-compatible probes (via GDB server; not all are fully tested)

If your probe is not natively supported by MCUViewer (for example, TI C2000 probes), you can use the [Serial Driver](#SerialDriver) solution instead. This allows MCUViewer to communicate with any target device that provides a serial interface, making it a universal fallback option.

## Installation

### Windows

The downloaded *.zip file contains an installer and a portable version. The portable version might be preferable in some cases as it does not require admin rights.

* Installer - unpack the *.zip file and double click `MCUViewer-x.y.z-win64.exe`. Follow the instructions.
* Portable version - unpack the *.zip file and copy the `MCUViewer-x.y.z-win64-portable` folder to a preferred location. Run by double clicking the `MCUViewer.exe` file from its `bin` directory.

```{note}
Minimum supported version is Windows 10.
```

### Linux

The downloaded *.zip file contains a *.deb package and an AppImage.

* *.deb package - install it using:
`sudo apt install ./MCUViewer-x.y.z-Linux.deb`
* AppImage - a single file that runs without installation on most distributions. Make it executable and run it:
`chmod +x MCUViewer-x.y.z-x86_64.AppImage && ./MCUViewer-x.y.z-x86_64.AppImage`

The default *.elf parser uses the system gdb. The *.deb package installs it as a dependency - when using the AppImage please make sure it's present by typing `gdb --version` in your terminal window, or switch to the built-in DWARF parser (see {ref}`AcquisitionSettings`). 

If your ST-Link is not detected, copy the files from the `udevrules` folder of the *.zip file to `/etc/udev/rules.d/`, reload the rules with `sudo udevadm control --reload-rules && sudo udevadm trigger` and reconnect the probe.

```{note}
Minimum supported version is Ubuntu 22.04 LTS. On other distributions the AppImage needs glibc 2.35 or newer, for example Debian 12 or Fedora 36.
```

### MacOS

Download the *.zip file matching your Mac - Apple Silicon (ARM) or Intel (x86) - and unpack it. Open the *.dmg file and drag and drop the MCUViewer app to Applications folder. If the application does not run due to unverified source, make sure to allow it in the security preferences (Privacy & Security -> Security -> "Open Anyway"). 

```{note}
Minimum supported version is macOS 14 (Sonoma).
```

## Project files

MCUViewer projects are saved as *.mcuv files (`File -> Save` / `Save As...`, or automatically - see {ref}`GeneralSettings`). Projects created with MCUViewer 1.2.x (*.mcuvproj) can be opened directly - they are converted and saved as a *.mcuv file next to the original, which stays untouched.

(QuickStartViewer)= 
## Quick Start - Variable Viewer

```{figure} ./images/VarViewerWhite.png
:alt: Connection for the Variable Viewer - the target connected to the debug probe over SWD and the probe to the PC with the *.elf file over USB
:width: 1000px
:align: center
```

The Variable Viewer module samples the addresses of selected variables at regular time intervals. It is generally well-suited for medium-frequency signals, as the sampling rate is limited by the SWD speed and the type of probe used. If high-speed readout is required, please refer to the {ref}`Recorder` section or try the SWO-based Trace Viewer.

Your target should be connected to the debug probe using SWDIO, SWCLK, and GND pins.

1. Select the `*.elf` file of your project in `Options->Acquisition`.  
2. Choose the debug probe.  
3. Close the `Options->Acquisition` window and click the `Import variables` button.  
4. Select the variables you want to visualize and click `Import`.  
5. Drag and drop the selected variables onto a plot.  
6. Click the large `STOPPED` button (or press `Space`) to start data acquisition.  
7. To hold the plots around an event, switch on the {ref}`Trigger` below the button, or click `SINGLE` to capture the event once.

In case of any errors make sure to visit {ref}`VariableViewer` and {ref}`FAQ`


## Quick Start - Trace Viewer

```{figure} ./images/TraceViewerWhite.png
:alt: Connection for the Trace Viewer - the target connected to the debug probe over SWD and SWO, and the probe to the PC over USB
:width: 1000px
:align: center
```

The Trace Viewer module parses SWO trace data and displays the results in the form of plots. It enables visualization of high-speed signals with minimal overhead, as well as digital plots for visualizing and profiling interrupt execution.

Your target should be connected to the debug probe using the `SWDIO`, `SWCLK`, `SWO`, and `GND` pins.

1. Switch to the `Trace Viewer` tab.  
2. Select the trace probe in `Options → Acquisition`, then close the window.  
3. Enter your core frequency in kHz in the main window.  
4. Select a trace prescaler - start with a relatively high value (e.g., ~20), as this depends heavily on your debug probe and SWD setup. The resulting SWO clock is shown below the prescaler.  
5. In your code, place special markers:


Example for digital data: 
```c
ITM->PORT[x].u8 = 0xaa; //enter tag 0xaa - plot state high
foo();
ITM->PORT[x].u8 = 0xbb; //exit tag 0xbb - plot state low
```
And for tracing "analog" signals you can use: 
```c
float a = sin(10.0f * i);          // some high frequency signal to trace
ITM->PORT[x].u32 = *(uint32_t*)&a; // type-pun to the desired size: sizeof(float) = sizeof(uint32_t)
```
or

```c
uint16_t a = getAdcSample();       // some high frequency signal to trace
ITM->PORT[x].u16 = a;              
```

where x is the channel number in MCUViewer. Moreover you need to configure the SWO pin of your microcontroller. 

6. Click the large `STOPPED` button to begin acquisition

In case of any errors please visit {ref}`TraceViewer` and {ref}`FAQ`

## License

MCUViewer is distributed under the EULA License. The license is available [online](https://mcuviewer.com/legal/eula/) and after installation in:

* Windows: `C:\Program Files\MCUViewer\bin`
* Linux: `/usr/local/MCUViewer`
* MacOS: `Applications/MCUViewer.app/Contents/Resources`

```{note}
MCUViewer may not support all microcontroller targets. Users are responsible for verifying compatibility with their target device before purchase or deployment. 
```

For questions regarding licensing, contact contact@mcuviewer.com. 

## Reporting bugs or improvements

To report an issue or a feature request please contact us at contact@mcuviewer.com or start a new issue on the [MCUViewer GitHub repository](https://github.com/klonyyy/MCUViewer). 

In case of a bug, please provide the following information to make it easier to reproduce and fix: 

1. MCUViewer version
2. Operating system and version
3. Debug probe and target type
4. Log file (log directory can be found in `Settings->General` window)
5. Steps to reproduce, screenshots or videos of the issue

If MCUViewer crashes, it offers to send a crash report the next time it is started. The report contains the crash details with a memory dump of MCUViewer, the MCUViewer version, your OS version and an anonymous device id. You can also attach the log file, the *.elf file and the project file. Sending the report helps us fix the issue faster. The [Privacy Policy](https://mcuviewer.com/legal/privacy/) describes what it can contain.








  

