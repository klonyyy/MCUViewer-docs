# Documentation screenshots

Scripts that regenerate the screenshots and GIFs of the documentation from a running MCUViewer.

```
tools/screenshots/
  ShotLib.ps1     helpers: instance, input, capture, GIFs, MCP client, annotation build
  annotate.py     spec -> .drawio (callouts, dashed areas, drag paths)
  All.ps1         runs everything in order and builds all images
  shots/*.ps1     one script per screen - brings the app into a state and saves raw/<name>.png
  specs/*.json    one spec per documentation image - raw image, output path, annotations
  raw/*.png       captured screenshots (1324x1000 client area of the window or a cropped dialog)
```

## Requirements

- Windows, MCUViewer installed in `C:\Program Files\MCUViewer`, a license loaded in MCUViewer (the window title shows the plan).
- draw.io desktop (`C:\Program Files\draw.io`), Python 3, ffmpeg (GIFs, cropping and compressing the exported PNGs).
- An ST-Link with an STM32G474 running `example/STM32/MCUViewer_test` from the MCUViewer repository. Nothing is flashed - the scripts only read and write RAM variables (and `OpenOCD.ps1` runs OpenOCD with `resume` on attach).
- `D:\MCUViewer_test.lic` and `D:\MCUViewer_test_seat.lic` for the General Settings shots (parameters of `GeneralSettings.ps1`).

## Usage

```powershell
.\All.ps1                          # everything: starts the instance, all shots, builds all images
.\All.ps1 -BuildOnly               # only rebuild images from raw/ + specs/ (e.g. after moving a callout)
. .\ShotLib.ps1; Start-ShotInstance ..\..\example_project\example.mcuv   # start the instance by hand
.\All.ps1 -Only Trace,Recorder     # selected shots on the running instance
```

How the instance works:

- It runs with its own `%APPDATA%` (`%LOCALAPPDATA%\MCUViewer-docs`), so the user's config, recent projects and layout are not touched. The config is copied from the user's one (license included).
- The window sits at x=4000, outside of every monitor, so the real mouse never hovers it. If it gets minimized (Win+D), `Use-ShotInstance` restores it.
- Input goes through window messages posted while the GUI thread is suspended (see `ShotNative.Burst`); state changes that are easier through the API go through the built-in MCP server (`Invoke-Mcp`).
- Coordinates in scripts (clicks, pixel checks, `-Crop`) are screenshot pixels of the whole 1326x1032 window, title bar included.
- Published images have no title bar and no frame - any light line around an image stands out on the dark theme of the site. `Save-Shot` and `Save-ShotGif` keep only the client area (the window without the 31 px title bar and the 1 px border of Windows, so raw pixel = screenshot pixel - (1, 31)), and `Build-ShotAnnotation` crops away the margin draw.io leaves around an export. Coordinates in specs and in `Hide-ShotRegion` are therefore pixels of the raw image.

## Adding or changing an image

1. Write or extend a `shots/<Name>.ps1` that gets the app into the right state and calls `Save-Shot "<Name>"` (optionally `-Crop x,y,w,h` for a dialog).
2. Write `specs/<Name>.json`:

```json
{
  "image": "raw/<Name>.png",
  "output": "<Page>/images/<Name>.drawio",
  "callouts": [{"n": 1, "circle": [x, y], "target": [x, y]}],
  "areas": [{"rect": [x, y, w, h]}],
  "paths": [{"points": [[x, y], [x, y], [x, y]]}]
}
```

   `circle` is the top-left corner of the 50x50 numbered circle; `targets` (a list) draws several lines from one circle. Without annotations the `output` is a `.png` and the screenshot is copied.
3. `Build-ShotAnnotation <Name>` (or `All.ps1 -BuildOnly`) writes the `.drawio` and exports the `.png` next to it (draw.io, scale 2, transparent background; ffmpeg crops it to the screenshot and compresses it).

## Quirks worth knowing

- A single click on a tree arrow does not register - double-click the label (`Expand-ShotGroup0`).
- Dock tabs (Var Viewer / Trace Viewer) need the button held over several frames - `Show-ShotVarViewer` / `Show-ShotTraceViewer`. The last shown tab is restored on start.
- Menus need mouse movement between frames before they react; `Invoke-ShotClick` already does it.
- Escape closes dialogs but leaves a keyboard nav frame - `Close-ShotDialog` clicks the status bar afterwards.
- When the app is not focused it runs at 10 fps; while acquiring at 60 fps. Clicking STOP is unreliable then - use `Send-ShotKey 0x20` (Space).
- The Hardware ID in General Settings identifies the computer - `GeneralSettings.ps1` paints it over in the raw image (`Hide-ShotRegion`), because the `.drawio` files embed the raw image.
- `GeneralSettings.ps1` takes `GeneralSettingsOnlineLicense` only while the test seat license has a free seat (without one there is no `Take` button) and warns otherwise. There is no spec for it yet, the published image is an older one made by hand.
- The trace SWO clock above the ST-Link's 24 MHz refuses to start; prescaler 6 gives error frames for `TraceErrors`.
- Input is queued and worked through at the frame rate of the app, so a script that continues too early clicks into the state of the previous one. Wait for the result (`Wait-Shot`, `Invoke-ShotClickUntil`) instead of a fixed time, and look at the raw images after a run - a script that finishes is no proof of the right picture.
- The triggers of a sampling group and of the trace cannot be set through MCP - their settings are stored in `example.mcuv`, `Trigger.ps1` and `Trace.ps1` only click `SINGLE`.
- Only one program can use the ST-Link: another MCUViewer keeps it connected after a run too. Refreshing the probe list then saves `No debug probes found!` as the probe serial number in `example.mcuv` - do not commit that.
- `AcquisitionJlink` needs no J-Link: over TCP/IP the serial number is a text field. Over USB without a J-Link the list would be empty with a red frame.
- Values written to the target stay there until it is reset - after writing by hand click `Reset` in the menu bar, otherwise the curves look different from the other images.
- Variables added through MCP get random colours.
- The MCP server drops idle sessions; `Invoke-Mcp` reconnects.
- draw.io is started with `ELECTRON_RUN_AS_NODE` removed, which the VS Code terminal sets.

`Introduction/images/VariableViewer.mp4` and `Recorder/images/RecorderDemo.mp4` are recorded by hand, no script makes them. A video in a `{figure}` plays by itself, muted and looped, and is several times smaller than the same GIF.

Run on its own, not by `All.ps1`: `shots/NetworkProbe.ps1 -ProbeAddress <ip>` (`Examples/NetworkProbe/images/AcquisitionSettings.png`) - needs a NETWORK PROBE on the same network as the PC.

Not covered (need other hardware or old setups): `Examples/C2000/*`, `Examples/GDBServer/*`, `SerialDriver/images/Setup.png`, `Profiling*.png`, `Speedup.gif`, `SerialDriverDetected.png`, `GeneralSettingsOnlineLicense.png` (needs a free seat on the test seat license).
