# Wireless NETWORK PROBE example - Examples/NetworkProbe/images/AcquisitionSettings.png.
# Needs a NETWORK PROBE on the same network as the PC (no target needed - nothing connects, the window only searches
# for probes). Not part of All.ps1's order; run it on the running instance:
#   . .\ShotLib.ps1; Start-ShotInstance ..\..\example_project\example.mcuv
#   .\shots\NetworkProbe.ps1 -ProbeAddress 192.168.1.19
# The address has to be the one the probe answers the search from, so the Probe list shows it as selected.
param(
    [Parameter(Mandatory = $true)][string]$ProbeAddress,
    [int]$Port = 2023,
    [string]$StlinkSerial = "002B001F3431511531343632"
)
. "$PSScriptRoot\..\ShotLib.ps1"
Use-ShotInstance

$repo = Resolve-Path "$PSScriptRoot\..\..\.."
$out = Join-Path $repo "Examples\NetworkProbe\images"
$dialog = @(214, 193, 898, 677)   # Options -> Acquisition, as in OpenOCD.ps1

Show-ShotVarViewer
Invoke-Mcp "stop_acquisition" | Out-Null
try {
    Invoke-Mcp "set_debug_probe" @{ type = "network_probe"; speed_khz = 8000; keep_connection = 1 } | Out-Null
    Invoke-Mcp "configure_probe" @{ ip = $ProbeAddress; port = $Port } | Out-Null

    # opening the window starts the search (500 ms); Open-ShotAcquisitionSettings waits long enough for it
    Open-ShotAcquisitionSettings
    Clear-ShotHover
    Save-Shot "NetworkProbeAcquisitionSettings" -Crop $dialog | Out-Null
    New-Item -ItemType Directory -Force $out | Out-Null
    Copy-Item (Join-Path $script:ShotRawDir "NetworkProbeAcquisitionSettings.png") (Join-Path $out "AcquisitionSettings.png") -Force
    Close-ShotDialog
}
finally {
    Invoke-Mcp "set_debug_probe" @{ type = "stlink"; serial_number = $StlinkSerial; speed_khz = 10000; keep_connection = 1 } | Out-Null
}
