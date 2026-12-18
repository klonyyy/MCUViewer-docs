# Options -> Acquisition of the Var Viewer: AcquisitionSettings.png with an ST-Link (used by AcquisitionGeneral and
# AcquisitionAdvanced) and AcquisitionJlink.png with a J-Link (used by AcquisitionDebugProbe).
# No J-Link is needed: over TCP/IP its serial number is typed in instead of picked from the list of connected probes.
. "$PSScriptRoot\..\ShotLib.ps1"
Use-ShotInstance

$serial = (Get-Content "$PSScriptRoot\..\..\..\example_project\example.mcuv" -Raw | ConvertFrom-Json).machine.viewer_probe_serial

# the blue "Done" button of the window - the same place is dark plot margin while it is closed
$isOpen = { $c = Get-ShotPixel 600 848; $c[2] -gt 90 -and $c[2] -gt $c[0] + 50 }

Show-ShotVarViewer
try {
    Invoke-Mcp "set_debug_probe" @{ type = "stlink"; serial_number = $serial; speed_khz = 10000; mode = "normal"; keep_connection = 1 } | Out-Null
    Invoke-Mcp "set_sampling" @{ sample_frequency_hz = 1000; viewport_width_ms = 500 } | Out-Null

    # a short run, so that the window lies over filled plots and the probe is connected
    Invoke-Mcp "start_acquisition" | Out-Null
    Wait-Shot { (Invoke-Mcp "get_curve_data" @{ name = "test.a"; max_points = 1 } | ConvertFrom-Json).time_end_s -gt 1.0 } "one second of samples"
    Invoke-Mcp "stop_acquisition" | Out-Null
    Wait-Shot { (Invoke-Mcp "get_acquisition_state") -match "STOP" } "the acquisition to stop"

    Open-ShotAcquisitionSettings
    Wait-Shot $isOpen "the acquisition settings"
    Clear-ShotHover
    Save-Shot "AcquisitionSettings"
    Close-ShotDialog

    Invoke-Mcp "set_debug_probe" @{ type = "jlink"; serial_number = "506003225"; speed_khz = 10000; mode = "hss"; keep_connection = 1 } | Out-Null
    Invoke-Mcp "configure_probe" @{ device = "Cortex-M4"; connection = "tcp_ip" } | Out-Null
    Open-ShotAcquisitionSettings
    Wait-Shot $isOpen "the acquisition settings"
    Clear-ShotHover
    Save-Shot "AcquisitionJlink"
    Close-ShotDialog
} finally {
    Invoke-Mcp "set_debug_probe" @{ type = "jlink" } | Out-Null
    Invoke-Mcp "configure_probe" @{ connection = "usb" } | Out-Null
    Invoke-Mcp "set_debug_probe" @{ type = "stlink"; serial_number = $serial; mode = "normal" } | Out-Null
}
