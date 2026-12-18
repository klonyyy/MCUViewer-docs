---
description: "Capture very high-speed signals even over slow or isolated SWD links by adding the MCUViewer recorder module to your firmware, then plot the recorded data."
---
(Recorder)= 
# Recorder 

The recorder module allows visualization of very high-speed signals, even on low-cost targets or when SWD communication speed is limited due to galvanic isolators or long cables. It is more intrusive than using a sampling group, as it must be compiled into your project-although the runtime penalty is usually minimal.

```{figure} ./images/RecorderDemo.mp4
:alt: MCUViewer Recorder plotting signals sampled at 33 kHz - switching the trigger on, changing the signal frequency, measuring with cursors and statistics
:width: 1000px
:align: center
```

## Recorder setup

* Copy the recorder folder from the downloaded MCUViewer *.zip file to your project. The recorder module on the target side consists of three files: 

    - `recorder.c`
    - `recorder.h`
    - `recorderDefines.h`

* Add the recorder folder to the build system. 
* Modify the recorderDefines.h file to match your system configuration.
* Call recorderStep() function at the end of your high-frequency interrupt. Make sure the recorderStep() function cannot be preempted by other interrupts.
* Compile the project and select the *.elf file in the Options->Acquisition window.
* Select the debug probe. 
* Enable the recorder module by ticking the `Enable recorder` checkbox (1) in the Options->Acquisition window.
* Click the `Detect recorder` button (2). If it is detected correctly there should be no errors, just a `Recorder detected!` information with all fields filled in as in the `recorderDefines.h` file. If an older recorder version is detected, a message asks you to update the recorder files in your project.

In case of errors please first see the {ref}`FAQ` section and {ref}`Examples` section.

```{figure} ./images/RecorderSettings.png
:alt: Recorder section of the Acquisition Settings window with the recorder detected
:width: 1000px
:align: center
```

(RecorderUsage)=
## Recorder usage

After successful setup it is now possible to add a new recorder group. Proceed to the {ref}`PlotGroupTree` section, right click and select `New->Recorder group`. An existing sampling group can also be duplicated as a recorder group with `Copy to recorder group`.

Add the variables to a curve plot of the group and start the acquisition with one of the two buttons:

- `START` - records continuously. With the trigger off, the plots show one recording after another. With the trigger on, they show the recording around each trigger and hold it until the next one.
- `SINGLE` - records once around the next trigger, then stops. It switches the trigger on if it is off.

(RecorderTrigger)=
### Recorder trigger

The trigger of a recorder group is set in the same strip below the `START` button as the trigger of a sampling group (see {ref}`Trigger`). The difference is that it runs on the target: the recorder checks the source with every sample it stores, so without downsampling the trigger is as exact as the recorder timebase.

```{figure} ./images/RecorderUsage.png
:alt: Trigger menu of a recorder group next to a curve plot with the trigger line and the level line
:width: 1000px
:align: center
```

1. Tick the checkbox to switch the trigger on.
2. Click the strip to open the trigger menu.
3. `Source` - the variable used as the trigger signal. Variables on visible curve plots of the group are available. Selecting another source sets the level back to 0.
4. `Edge` and `Level` - the trigger fires when the source crosses the level upwards (`Rising`) or downwards (`Falling`).
5. `Capture` section - length of the recording and position of the trigger in it, see below.
6. Click `SINGLE` to make just one recording.
7. The `T` line marks the trigger. Drag it to set how much of the recording lies before the trigger. The time axis is counted from this line.
8. The level line is shown on the plots that contain the source. Drag it to change the level.

The lines are shown only when the trigger is on. If a line is out of view or the curves are cut off, double-click the plot area to fit the plot.

While the recorder waits for the trigger, the main button shows `RUNNING` and the status bar at the bottom of the window shows `Waiting for trigger...`. If nothing is recorded, check that the level lies within the range of the signal, or switch the trigger off to see the signal first.

```{warning}
Post-processed variables (for example error bits) should not be used as the trigger source. The recorder compares the raw value from the memory, so the trigger may fire elsewhere than the plot suggests. The menu marks such a source with an orange frame.
```

### Recording length

The recorder buffer holds a fixed number of samples, shared by all recorded variables - the fewer variables on the curve plots, the longer the recording:

`recording length = buffer size / size of one sample of all variables × timebase × (Downsample + 1)`

For example, a buffer of 120000 bytes holds 15000 samples of two `float` variables, which is 150 ms with a timebase of 10 µs.

The `Capture` section of the trigger menu sets:

- `Viewport [ms]` - length of the recording. A longer recording is made by skipping samples, so this field changes `Downsample` and is rounded up to the next possible length.
- `Position [%]` - share of the recording before the trigger.
- `Downsample` - number of samples skipped between two stored ones. Increase it to record for longer at a lower sampling rate. The trigger does not see the skipped samples either, so it can miss events shorter than the time between two stored samples.

`Viewport [ms]` and `Position [%]` become available once the recorder has run, because the number of samples in the buffer depends on the recorded variables. `Viewport [ms]` and `Downsample` also apply when the trigger is off.
