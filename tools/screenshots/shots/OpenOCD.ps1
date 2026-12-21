# STM32 and OpenOCD example - Examples/STM32_OpenOCD/images/AcquisitionSettings.png and Flashing.png, with -Gif also Start.gif.
# Starts OpenOCD with the ST-Link the same way the example does (the target is resumed on gdb attach, nothing is
# flashed), connects MCUViewer to it as GDBSERVER, makes a short run and switches back to the ST-Link probe.
param(
    [string]$OpenOcd = "openocd",
    [switch]$Gif
)
. "$PSScriptRoot\..\ShotLib.ps1"
Use-ShotInstance

$repo = Resolve-Path "$PSScriptRoot\..\..\.."
$out = Join-Path $repo "Examples\STM32_OpenOCD\images"
$serial = (Get-Content (Join-Path $repo "example_project\example.mcuv") -Raw | ConvertFrom-Json).machine.viewer_probe_serial
$dialog = @(214, 193, 898, 677)
$isListening = { [bool](Get-NetTCPConnection -State Listen -LocalPort 3333 -ErrorAction SilentlyContinue) }
# the blue "Done" buttons of the windows - the same places are dark plot margin while they are closed
$isAcquisitionOpen = { $c = Get-ShotPixel 600 848; $c[2] -gt 90 -and $c[2] -gt $c[0] + 50 }
$isFlashingOpen = { $c = Get-ShotPixel 600 757; $c[2] -gt 90 -and $c[2] -gt $c[0] + 50 }

if (& $isListening) { throw "port 3333 is already in use - is another OpenOCD running?" }
Show-ShotVarViewer
Invoke-Mcp "stop_acquisition" | Out-Null
# release the ST-Link: "Connected" in the menu bar disconnects the probe, the field turns red
$isConnected = { $c = Get-ShotPixel 1027 42; $c[1] -gt $c[0] + 40 }
if (& $isConnected) { Invoke-ShotClick 1063 42; Wait-Shot { -not (& $isConnected) } "the ST-Link to be released" }

$ocdArgs = @('-c', 'gdb_port 3333', '-f', 'interface/stlink.cfg', '-f', 'target/stm32g4x.cfg', '-c', 'adapter speed 20000',
             '-c', '$_TARGETNAME configure -event gdb-attach { resume }', '-c', 'gdb memory_map disable')
$ocd = Start-Process -FilePath $OpenOcd -ArgumentList ($ocdArgs | ForEach-Object { "`"$_`"" }) -PassThru -WindowStyle Hidden `
    -RedirectStandardError (Join-Path $env:TEMP "mcuviewer-docs-shots\openocd.log")
try {
    Wait-Shot $isListening "OpenOCD to listen on port 3333 (see openocd.log)"

    Invoke-Mcp "set_debug_probe" @{ type = "gdbserver"; keep_connection = 0 } | Out-Null
    Invoke-Mcp "configure_probe" @{ ip = "127.0.0.1"; port = 3333 } | Out-Null

    Open-ShotAcquisitionSettings
    Wait-Shot $isAcquisitionOpen "the acquisition settings"
    Clear-ShotHover
    Save-Shot "OpenOCDAcquisitionSettings" -Crop $dialog
    Copy-Item (Join-Path $script:ShotRawDir "OpenOCDAcquisitionSettings.png") (Join-Path $out "AcquisitionSettings.png") -Force

    if ($Gif) {
        # starts with the settings window open, closes it and runs the acquisition for a few seconds
        Save-ShotGif (Join-Path $out "Start.gif") -Seconds 10 -Fps 10 -Actions @{
            1.5 = { Close-ShotDialog }
            3.0 = { Send-ShotKey 0x20 }
            8.5 = { Send-ShotKey 0x20 }
        }
    } else {
        Close-ShotDialog
        # proves that the setup of the example works: samples arrive through OpenOCD
        Invoke-Mcp "start_acquisition" | Out-Null
        Wait-Shot { (Invoke-Mcp "get_curve_data" @{ name = "test.a"; max_points = 1 } | ConvertFrom-Json).time_end_s -gt 1.0 } "one second of samples through OpenOCD"
        Invoke-Mcp "stop_acquisition" | Out-Null
    }
    Wait-Shot { (Invoke-Mcp "get_acquisition_state") -match "STOP" } "the acquisition to stop"

    Open-ShotFlashingSettings
    Wait-Shot $isFlashingOpen "the flashing settings"
    Clear-ShotHover
    Save-Shot "OpenOCDFlashing" -Crop @(264, 282, 799, 500)
    Copy-Item (Join-Path $script:ShotRawDir "OpenOCDFlashing.png") (Join-Path $out "Flashing.png") -Force
    Close-ShotDialog
}
finally {
    Invoke-Mcp "stop_acquisition" | Out-Null
    Start-Sleep -Seconds 1
    Stop-Process -Id $ocd.Id -ErrorAction SilentlyContinue
    Invoke-Mcp "set_debug_probe" @{ type = "stlink"; serial_number = $serial; speed_khz = 10000; keep_connection = 1 } | Out-Null
}
