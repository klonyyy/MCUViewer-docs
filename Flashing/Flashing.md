---
description: "Flash firmware directly from MCUViewer with a custom command for J-Link, STM32CubeProgrammer or any other tool, and test the command before use."
---
(Flashing)=
# Flashing

The Flashing window lets you configure a custom command used to flash your firmware directly from MCUViewer. Open it by selecting `Options -> Flashing` from the top menu.

```{figure} ./images/Flashing.png
:alt: MCUViewer Flashing window with a custom flash command
:width: 1000px
:align: center
```

1. `Firmware file` - path to the firmware file used by the flash command. Click the `...` button to browse for a file. Disabled when `Use *.elf file` is checked.
2. `Use *.elf file` - when checked, the `{file}` macro in the flash command is replaced with the *.elf file path set in `Options -> Acquisition` instead of the `Firmware file` field.
3. `Flash command` - the command line used to flash the firmware. Use the `{file}` macro anywhere in the command - it will be replaced with the firmware file (or *.elf file) path. 

For example, for a JLink probe:

   ```
   "C:\Program Files\SEGGER\JLink_V942\JLink.exe" -autoconnect 1 -commandfile {file}
   ```

or STLink probe:

   ```
   STM32_Programmer_CLI -c port=SWD freq=4000 -w {file} -v -rst
   ```


4. `Timeout [s]` - when checked, the flash command is aborted automatically if there is no output for the specified number of seconds (1-3600). When unchecked, a default timeout of 15 seconds is used.
5. `Test flash` - runs the flash command immediately from within the Flashing window, so you can verify it works correctly before closing the settings. The live output is displayed in the `Test output` box below. This button is disabled while the acquisition is running.

## Flashing from the main window

Once a flash command is configured, the `Flash` button becomes active - in the {ref}`VariableViewer` next to `Import variables` and `Refresh addresses`, and in the {ref}`TraceViewer` below the trigger. Clicking it stops the current acquisition (if running), disconnects the debug probe so that the flash tool can use it, and runs the configured flash command. The live command output is shown in a popup window, where flashing can also be aborted. The popup closes automatically after a successful flash - in case of an error it stays open with the full output.

```{note}
If MCUViewer detects that the *.elf file has changed, the `Flash` button is highlighted with a "Flash updated file" label as a reminder to reflash before continuing. See `Stop on *.elf change` in {ref}`AcquisitionSettings`.
```
