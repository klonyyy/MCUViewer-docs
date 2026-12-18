# Single capture around a trigger on test.a with the trigger menu open - VariableViewer/images/Trigger.png
# The trigger source and level are stored in example.mcuv; SINGLE switches the trigger on, it is switched off at the end.
. "$PSScriptRoot\..\ShotLib.ps1"
Use-ShotInstance

Invoke-ShotClickUntil 107 747 { Test-ShotPixelLit 140 747 }    # select plot "test" in the tree
Invoke-ShotClick 487 111 -WaitMs 0                             # SINGLE - stops by itself
# the run takes longer than the 500 ms window, so it cannot start and end between two checks
Wait-Shot { (Invoke-Mcp "get_acquisition_state") -match "RUN" } "the single capture to start"
Wait-Shot { (Invoke-Mcp "get_acquisition_state") -match "STOP" } "the single capture to complete"
Clear-ShotHover

# the menu is open once its "Pulse" button covers the "search" row of the panel
Invoke-ShotClickUntil 545 151 { $c = Get-ShotPixel 440 203; $c[2] -gt 90 -and $c[2] -gt $c[0] + 50 }
Clear-ShotHover
Save-Shot "Trigger"

Send-ShotKey 0x1B
Set-ShotCheckbox 23 151 $false
Clear-ShotHover
