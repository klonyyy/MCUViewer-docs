---
description: "Collect high-frequency data from Cortex-M cores over SWO: profile interrupts and plot digital and analog signals with almost no runtime overhead."
---
(TraceViewer)=
# Trace Viewer

The Trace Viewer module makes use of the SWO output to collect very high-frequency data from the target device. It allows you to profile interrupts or display high-speed signals in the form of plots. It has almost no runtime overhead - only a single register write is needed per data point.

```{note}
Trace Viewer is available on cores that support SWO. Cortex-M0 and Cortex-M0+ are not supported.
```

Trace Viewer window consists of four main parts:

1. [Control panel](#ControlPanelTrace) - main control panel.
2. [Indicators](#Indicators) - trace status and error indicators.
3. [Channels list and settings](#Channels) - list of all channels and quick-access settings.
4. [Channels canvas](#ChannelsCanvas) - plots are drawn here.

```{figure} ./images/TraceViewer.png
:alt: MCUViewer Trace Viewer window with the control panel, indicators, channel list and plots
:width: 1000px
:align: center
```

(ControlPanelTrace)=
## Control panel

The control panel includes the main buttons, the trigger and a few quick-access settings:

1. **START/STOP** button - starts and stops the trace (shortcut: `Space`). The button shows the state of the trace: `STOPPED`, `RUNNING`, `WAITING FOR TRIGGER` and `TRIGGERED` (see {ref}`TraceTrigger`), `WAITING FOR TARGET` (see `Wait for target` in {ref}`TraceAcquisitionSettings`) or `ERROR`. The status bar at the bottom of the window shows what caused the error.
2. **SINGLE** button - captures the window around the next trigger, then stops the trace.
3. **Trigger** - the checkbox switches the trigger on, a click on the strip opens its menu, see {ref}`TraceTrigger`.
4. **Flash** button - flashes the firmware using the command configured in {ref}`Flashing`.
5. `Core frequency [kHz]` - frequency of the target core in kHz.
6. `Trace prescaler` - sets the SWO clock. The lower the prescaler, the more data fits on the SWO line, but the speed of the debug probe might be a limiting factor.
7. `SWO clock` - the resulting SWO clock (core frequency / (prescaler + 1)). After the first start the maximum SWO clock of your probe is shown next to it - if the SWO clock is too high it turns red and the trace does not start until the trace prescaler is increased.
8. `Should reset` - check if the target should be reset before starting the trace.

The settings 5 - 8 can be changed only when the trace is stopped.

```{figure} ./images/TraceViewerControlPanel.png
:alt: Trace Viewer control panel with the START and SINGLE buttons, the trigger strip and the trace settings
:width: 1000px
:align: center
```

(TraceTrigger)=
## Trigger

The trigger shows the time window around an event, for example an interrupt that took longer than it should. It works like the trigger of the {ref}`VariableViewer`, but it watches a trace channel. The trigger is evaluated on the PC from the received trace, so it needs no changes in the firmware, and it is as exact as the timestamps of the trace.

```{figure} ./images/TraceTrigger.png
:alt: Trigger menu of the Trace Viewer next to the channels showing the window around a trigger
:width: 1000px
:align: center
```

1. Tick the checkbox to switch the trigger on. From now on `START` shows the window around each trigger, and holds it until the next one. When the trigger is off, the plots run freely.
2. Click the strip to open the trigger menu.
3. Select the trigger type.
4. Select the `Source` - any channel ticked in the [channels list](#Channels) - and set the condition.
5. Set the time window in the `Capture` section.
6. Click `SINGLE` to capture just one window - the trace stops as soon as it is complete. `SINGLE` switches the trigger on if it is off.
7. The `T` line marks the trigger on all channels. Drag it to set how much of the window lies before the trigger. The time axis is counted from this line.
8. The level line is shown on the source if it is an analog channel. Drag it to change the level.

There is one trigger for all channels. It can be switched on, off and changed also while the trace is running.

### Trigger types

| Type | Fires when | Settings |
| --- | --- | --- |
| `Edge` | the source crosses the `Level` | `Slope` - `Rising`, `Falling` or `Either`. `Hysteresis` - how far the source has to move back past the level before the next crossing counts. Increase it when a noisy signal triggers too often. |
| `Pulse` | a pulse is longer (`>`) or shorter (`<`) than a limit, or its width is `inside` or `outside` two limits | `Polarity` - `High pulse` or `Low pulse`, and `Width`. |
| `Period` | the time between two rising edges meets the limits | `Measure` - set the limits as a `Period` or as a `Frequency`. |
| `Timeout` | the source has no edge for longer than set | `No edge for` - the longest time allowed between two edges. |

`Level` and `Hysteresis` are available only for analog channels. A digital channel triggers on its change between `L` and `H`.

For `Pulse`, `Period` and `Timeout`, the pulse, the period or the time without an edge that fired the trigger is shaded on the source channel.

A few examples for a digital channel that is high while `foo()` is executed:

- `foo()` takes too long - `Pulse`, `High pulse`, `Width` `>` the longest time allowed.
- `foo()` is called irregularly - `Period`, `outside` the shortest and the longest period allowed.
- `foo()` is no longer called - `Timeout` longer than its period.

```{note}
The `Edge` and `Pulse` triggers are available in all plans, `Period` and `Timeout` need a license. The `COMMUNITY` license is free for non-commercial use - select `Help -> Community license` to apply.
```

### Capture settings

- `Viewport [ms]` - width of the window shown. This is the same setting as `Viewport width [ms]` in {ref}`TraceAcquisitionSettings`.
- `Position [%]` - share of the window before the trigger. The trigger can fire only after the trace has been running for at least this long.
- `Holdoff [us]` - the shortest time from the end of one window to the next trigger.

While waiting, the main button shows `WAITING FOR TRIGGER` and the number of windows captured so far. If nothing is triggered, switch the trigger off to see the signal first, then check that the level or the limits match it. The data between the windows is kept as well - after stopping, pan or zoom out to see the rest of the run.

(Indicators)=
## Indicators

Indicators show the quality of the trace. If the `Core frequency` or `Trace prescaler` are incorrect, or there is too much data on the SWO line, the delayed frames or the error frames start to grow.

| Indicator | Meaning |
| --- | --- |
| `Frames total` | Number of frames received since the start. |
| `Sleep cycles` | Counts up while no data arrives from the probe. |
| `Error frames total` | Frames that could not be decoded. |
| `Error frames in view` | Samples received together with error frames since the start. These are the places marked on the plots. |
| `Dropped samples` | Samples that were received, but came in faster than MCUViewer could process them. They are missing on the plots. |
| `Delayed timestamp 1`, `2` and `3` | The SWO line was busy, so the timestamp (`1`), the data (`2`) or both (`3`) were sent late. The position of such samples on the time axis is not exact. |
| `Delayed timestamp 3 in 1 s` | `Delayed timestamp 3` frames within the last second of the trace. |

The indicators that need attention turn yellow or red. Having multiple `Error frames`, `Delayed timestamp 2` or `Delayed timestamp 3` frames may indicate that the trace bandwidth is not sufficient for the data being pushed. After the trace is stopped, the error frames are marked on the plots with red crosses and the delayed timestamp 3 frames with yellow crosses. The data around them should be ignored.

The trace stops by itself when there are too many of them:

- `Too many error frames!` - `Error frames in view` exceeded 100. The probe cannot follow the SWO clock or the core frequency is wrong. Check the core frequency and increase the trace prescaler.
- `Too many delayed timestamp 3 frames!` - more than 100 of them came within a second, so there is too much data for the SWO line. Disable some of the channels or write to them less often. You can also decrease the trace prescaler, as long as there are no error frames.

```{figure} ./images/TraceErrors.png
:alt: Trace Viewer indicators with error and delayed frame counters
:width: 1000px
:align: center
```

(Channels)=
## Channels list and settings

The channels list allows you to select channels and access their quick settings. A tick next to the channel name indicates that the channel is being used - uncheck unused channels to free some of the SWO bandwidth.

1. `Alias` – name of the channel (can be different from the channel number).
2. `Domain` – domain of the channel. Can be `analog` or `digital`. Digital channels represent only binary data (shown as `L`/`H`). Analog channels can represent all supported types.
3. `Type` – type of `analog` channel if used; depends on which variable you log in your code.
4. Example of a digital channel.
5. Example of an analog channel.

The channels can be ticked and unticked only when the trace is stopped.

Each channel can additionally display a statistics window and cursors (`X` for digital channels, `X`, `Y` or `X+Y` for analog ones), which work the same way as in the {ref}`VariableViewer` - also while the trace is running. The button next to the `Cursors` checkbox makes the cursors snap to samples.

```{figure} ./images/TraceViewerChannels.png
:alt: Trace Viewer channel list with per-channel settings
:width: 1000px
:align: center
```

(ChannelsCanvas)=
## Channels canvas

Channels canvas is where all plots are drawn. The same plot manipulation rules apply as in {ref}`VariableViewer`, with the exception that there is only one plot type - curve - and that the time axis of all channels is linked. Right-click an analog channel to set its Y-axis range (`Autofit`, `Autofit once` or `Manual limits`).

Scroll over a running plot to change the viewport width of all channels. This changes the `Viewport width [ms]` in {ref}`TraceAcquisitionSettings`. After the trace is stopped, the whole run is available - scroll to zoom and drag to move along the time axis. Only in very long runs the oldest data is dropped (see `Sample memory [MB]` in {ref}`GeneralSettings`).

(TraceAcquisitionSettings)=
## Trace acquisition settings

When the `Trace Viewer` tab is active, the `Options->Acquisition` window holds the trace settings:

- `Viewport width [ms]` - width of the plot viewport in milliseconds during acquisition, and the width of the window shown around a trigger.
- `Timeout [s]` - the trace is stopped when no trace data is received for this period.
- `Wait for target` - after pressing `START`, keep retrying until the trace probe and the target are connected instead of failing immediately.
- `Trace probe` - `STLINK`, `JLINK` or `NETWORK PROBE`, together with its `Debug probe S/N` and `SWD speed [kHz]`. J-Link also needs the `Target name`.
- `Log to file` - logs the trace data to a *.csv file, see {ref}`Logging`.

```{figure} ./images/TraceAcquisitionSettings.png
:alt: Trace acquisition settings with the viewport width, timeout, trace probe and logging
:width: 1000px
:align: center
```

## Setup

First make sure that the SWO of your microcontroller is connected to the debug probe and that the GPIO pin of the SWO is correctly configured. For example when configuring in CubeMX you have to select Debug as `Trace Asynchronous Sw` like in the picture below.

```{figure} ./images/SWOPinSetup.png
:alt: STM32CubeMX Debug option set to Trace Asynchronous Sw to enable the SWO pin
:width: 1000px
:align: center
```

In order to set up the trace viewer you need to place special "markers" in your code. These markers are simple register writes to the ITM (Instrumentation Trace Macrocell) peripheral. The values that have to be written differ based on plot you'd like to represent. 

### Digital plots

Measure execution time of `foo()`:
```c
ITM->PORT[x].u8 = 0xaa; //enter tag 0xaa - plot state high
foo();
ITM->PORT[x].u8 = 0xbb; //exit tag 0xbb - plot state low
```
where x is the channel number in MCUViewer.

### Analog plots

Displaying value of `a` variable as a function of time:
```c
float a = sin(10.0f * i);          // some high frequency signal to trace
ITM->PORT[x].u32 = *(uint32_t*)&a; // type-pun to the desired size: sizeof(float) = sizeof(uint32_t)
```
or

```c
uint16_t a = getAdcSample();       // some high frequency signal to trace
ITM->PORT[x].u16 = a;              
```

where x is the channel number in MCUViewer.

In case of analog plots it is necessary to change the plot type to analog and pick the desired variable type in MCUViewer. 

```{note}
During initial setup it is advised to try a digital plot on channel zero to make the setup as simple as possible
```

After downloading the modified firmware, switch to the `Trace Viewer` tab and select the trace probe in the `Options->Acquisition` window. Close the window, then set the core frequency and trace prescaler. Start with a high prescaler value of around 20, as it largely depends on your debug probe and SWD setup. Select only a single channel - for example, channel 0 - and press the start button.

In case of any errors please see the {ref}`FAQ`.
