# Options -> Flashing - Flashing/images/Flashing.png (the "Test flash" button is not pressed - it would flash the target)
. "$PSScriptRoot\..\ShotLib.ps1"
Use-ShotInstance

Show-ShotVarViewer

# a short run, so that the window lies over filled plots and the probe is connected
Invoke-Mcp "start_acquisition" | Out-Null
Wait-Shot { (Invoke-Mcp "get_curve_data" @{ name = "test.a"; max_points = 1 } | ConvertFrom-Json).time_end_s -gt 1.0 } "one second of samples"
Invoke-Mcp "stop_acquisition" | Out-Null
Wait-Shot { (Invoke-Mcp "get_acquisition_state") -match "STOP" } "the acquisition to stop"

Open-ShotFlashingSettings
# the blue "Done" button of the window - the same place is dark plot margin while it is closed
Wait-Shot { $c = Get-ShotPixel 600 757; $c[2] -gt 90 -and $c[2] -gt $c[0] + 50 } "the flashing settings"
Clear-ShotHover
Save-Shot "Flashing"
Close-ShotDialog
