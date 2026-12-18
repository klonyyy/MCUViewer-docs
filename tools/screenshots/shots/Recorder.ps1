# Recorder - Recorder/images/RecorderSettings.png and RecorderUsage.png.
# Needs the MCUViewer_test firmware (recorderStep() in the 100 kHz interrupt). The temporary recorder group is
# removed and the recorder disabled again at the end.
. "$PSScriptRoot\..\ShotLib.ps1"
Use-ShotInstance

Show-ShotVarViewer
Invoke-Mcp "set_recorder_enabled" @{ enabled = 1 } | Out-Null

try {
    Open-ShotAcquisitionSettings
    Invoke-ShotClick 501 596                         # Detect recorder
    # the status field changes from "Click the button above to detect recorder" to the shorter "Recorder detected!"
    Wait-Shot { -not (Test-ShotRegion 560 616 100 12 { param($c) ($c[0] + $c[1] + $c[2]) -gt 450 }) } "the recorder to be detected"
    Clear-ShotHover
    Save-Shot "RecorderSettings"
    Close-ShotDialog

    Invoke-Mcp "add_group" @{ name = "recorder group"; type = "recorder" } | Out-Null
    Invoke-Mcp "add_plot" @{ group = "recorder group"; name = "sine"; type = "curve" } | Out-Null
    Invoke-Mcp "add_variable_to_plot" @{ group = "recorder group"; plot = "sine"; variables = '["test.a","test.b"]' } | Out-Null
    Invoke-Mcp "set_active_group" @{ name = "recorder group" } | Out-Null
    Invoke-Mcp "set_recorder_trigger" @{ source_variable = "test.a"; edge = "rising"; value = 0.2; pre_trigger_samples = 3000 } | Out-Null

    # SINGLE - switches the trigger on and stops by itself
    Invoke-ShotClickUntil 487 111 { (Invoke-Mcp "get_recorder_settings") -match '"trigger_enabled":true' }
    # the new plot is empty until the buffer is read; every column of it is then crossed by the green test.a
    Wait-Shot { Test-ShotRegion 1000 170 1 760 { param($c) $c[1] -gt 120 -and $c[0] -lt 60 -and $c[2] -lt 60 } } "the recorded buffer"
    Wait-Shot { (Invoke-Mcp "get_acquisition_state") -match "STOP" } "the single capture to complete"

    # expand the recorder group (third row of the tree) so its plot is visible
    Invoke-ShotClickUntil 116 747 { Test-ShotPixelLit 48 773 } -Double
    # the menu is open once its "Rising" button covers the header of the variable table
    Invoke-ShotClickUntil 545 151 { Test-ShotBlue (Get-ShotPixel 170 230) }
    Clear-ShotHover
    Save-Shot "RecorderUsage"
    Send-ShotKey 0x1B
    Clear-ShotHover
} finally {
    Invoke-Mcp "set_active_group" @{ name = "new group0" } | Out-Null
    if ((Invoke-Mcp "list_groups") -match "recorder group") { Invoke-Mcp "remove_group" @{ name = "recorder group" } | Out-Null }
    Invoke-Mcp "set_recorder_enabled" @{ enabled = 0 } | Out-Null
}
