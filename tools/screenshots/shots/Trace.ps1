# Trace Viewer - TraceViewer/images/TraceViewer.png (also used by TraceViewerControlPanel and TraceViewerChannels),
#   TraceTrigger.png, TraceErrors.png and TraceAcquisitionSettings.png.
# Needs the MCUViewer_test firmware: ITM channels 0/1 are digital (1 kHz / 5 kHz tasks), channel 4 carries test.triangle.
# The triangle is too slow for the 80 ms viewport at its default frequency setting of 10, so it is sped up first (a RAM
# write through the Var Viewer - nothing is flashed; a target reset restores it). Its "50 kHz" task runs at about 2 kHz on
# the board, so the setting is not in real Hz: 800 gives about 32 Hz.
. "$PSScriptRoot\..\ShotLib.ps1"
Use-ShotInstance

# writes the frequency and reads it back from the target - only variables on a plot of the active group are sampled,
# so the variable gets a temporary group together with test.triangle
function Set-TriangleFrequency([int]$Setting) {
    $name = "test.triangleFrequency"; $group = "triangle setup"
    Show-ShotVarViewer
    try {
        foreach ($v in $name, "test.triangle") { Invoke-Mcp "add_variable" @{ name = $v } | Out-Null }
        Invoke-Mcp "refresh_variable_addresses" | Out-Null       # reads the address and the type (float) from the *.elf
        Invoke-Mcp "add_group" @{ name = $group; type = "sampling" } | Out-Null
        Invoke-Mcp "add_plot" @{ group = $group; name = "frequency"; type = "curve" } | Out-Null
        Invoke-Mcp "add_variable_to_plot" @{ group = $group; plot = "frequency"; variables = "[`"$name`",`"test.triangle`"]" } | Out-Null
        Invoke-Mcp "set_active_group" @{ name = $group } | Out-Null
        Invoke-Mcp "start_acquisition" | Out-Null
        Wait-Shot { (Invoke-Mcp "get_variable_value" @{ name = $name }) -match '"is_sampled":true' } "the frequency to be sampled"
        for ($i = 0; $i -lt 5; $i++) {
            Invoke-Mcp "set_variable_value" @{ name = $name; value = $Setting } | Out-Null
            Wait-Shot { (Invoke-Mcp "get_variable_value" @{ name = $name }) -match "`"value`":$Setting(\.0*)?[,}]" } "the triangle frequency setting $Setting"
            # lowered just after a peak, the small steps never bring the triangle back below its amplitude - it stays there
            $values = 1..5 | ForEach-Object { Start-Sleep -Milliseconds 50; [Math]::Abs([double](Invoke-Mcp "get_variable_value" @{ name = "test.triangle" } | ConvertFrom-Json).value) }
            if (($values | Measure-Object -Minimum).Minimum -le 1.0) { break }
            Invoke-Mcp "set_variable_value" @{ name = $name; value = 800 } | Out-Null
            Start-Sleep -Milliseconds 100
        }
        if ($i -eq 5) { throw "the triangle is stuck at its peak - reset the target" }
    } finally {
        Invoke-Mcp "stop_acquisition" | Out-Null
        Wait-Shot { (Invoke-Mcp "get_acquisition_state") -match "STOP" } "the Var Viewer to stop"
        Invoke-Mcp "set_active_group" @{ name = "new group0" } | Out-Null
        if ((Invoke-Mcp "list_groups") -match $group) { Invoke-Mcp "remove_group" @{ name = $group } | Out-Null }
        foreach ($v in $name, "test.triangle") { Invoke-Mcp "remove_variable" @{ name = $v } | Out-Null }
    }
}

# color of the main button: green while running, orange when stopped, red after an error
function Test-TraceRunning { $c = Get-ShotPixel 30 100; return ($c[1] -gt $c[0] + 40 -and $c[1] -gt $c[2] + 40) }

function Start-Trace { Send-ShotKey 0x20; Wait-Shot { Test-TraceRunning } "the trace to start" }

# double-click the CH4 Y axis - fits it to the data
function Set-Ch4Fit { Invoke-ShotClick 592 860 -Double -WaitMs 800; Clear-ShotHover }

function Stop-Trace {
    # Space toggles the acquisition - the trace may have stopped by itself (error frames)
    if (Test-TraceRunning) { Send-ShotKey 0x20 }
    Wait-Shot { -not (Test-TraceRunning) } "the trace to stop"
    Set-Ch4Fit
}

function Set-TracePrescaler([int]$Value) {
    Invoke-ShotClick 385 266 -WaitMs 300
    Set-ShotFieldText "$Value"
    Invoke-ShotClick 300 960 -WaitMs 500         # empty part of the left pane - applies the value
}

Set-TriangleFrequency 800
Show-ShotTraceViewer

try {
    # --- acquisition settings: 80 ms viewport ---
    Open-ShotAcquisitionSettings
    # the list is empty while the Var Viewer holds the probe - the S/N field has a red frame then
    $noProbe = { Test-ShotRegion 417 396 6 20 { param($c) $c[0] -gt 150 -and $c[1] -lt 70 -and $c[2] -lt 70 } }
    for ($i = 0; $i -lt 3 -and (& $noProbe); $i++) { Invoke-ShotClick 1092 406 -WaitMs 2500 }
    if (& $noProbe) { throw "no ST-Link found - is another program connected to it?" }
    Invoke-ShotClick 745 268 -WaitMs 400
    Set-ShotFieldText "80"
    Invoke-ShotClick 660 700 -WaitMs 800
    Close-ShotDialog

    # --- main view with CH4 selected ---
    Invoke-ShotClickUntil 100 701 { Test-ShotPixelLit 180 701 }
    Start-Trace
    Start-Sleep -Seconds 3                       # enough data to fill the viewport many times over
    Stop-Trace
    Save-Shot "TraceViewer"

    # --- the settings again, now with a clean run behind them instead of whatever the last run left ---
    Open-ShotAcquisitionSettings
    if (& $noProbe) { throw "the probe serial number is missing in the trace acquisition settings" }
    Clear-ShotHover
    Save-Shot "TraceAcquisitionSettings"
    Close-ShotDialog

    # --- trigger on a pulse of CH4; source, type and limits are stored in example.mcuv, see README ---
    Invoke-ShotClickUntil 487 111 { Test-ShotChecked 23 151 }        # SINGLE - switches the trigger on
    Wait-Shot { -not (Test-TraceRunning) } "the single capture to complete"
    Set-Ch4Fit
    # the menu is open once its selected "Pulse" button covers the "Flash" button
    Invoke-ShotClickUntil 545 151 { Test-ShotBlue (Get-ShotPixel 180 203) }
    Clear-ShotHover
    Save-Shot "TraceTrigger"
    Send-ShotKey 0x1B
    Set-ShotCheckbox 23 151 $false

    # --- prescaler close to the probe's SWO limit: error frames (below 6 the SWO clock exceeds the ST-Link's
    #     24 MHz and the trace refuses to start) ---
    Set-TracePrescaler 6
    Start-Trace
    Start-Sleep -Seconds 3
    Stop-Trace
    Save-Shot "TraceErrors"
} finally {
    if (Test-TraceRunning) { Send-ShotKey 0x20 }
    Send-ShotKey 0x1B                            # closes the menu or window an error left open
    Set-ShotCheckbox 23 151 $false
    Set-TracePrescaler 10
    Set-TriangleFrequency 10                     # the firmware default
}
