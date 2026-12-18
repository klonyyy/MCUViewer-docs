# Serial driver - SerialDriver/images/SerialDriver.png and (when detection works) SerialDriverDetected.png.
# Only the COM port is used, so another program may hold the debug interface of the ST-Link.
# The MCUViewer_test firmware runs the serial driver on USART3 (PC10, PC11) at 230400 baud. On the STM32G474 board used in
# October and December 2026 the COM port of the ST-Link gets no answer, so SerialDriverDetected.png was left as it was.
# The status text of a detection stays until MCUViewer is restarted - SerialDriver needs a fresh instance.
param(
    [string]$Port = "COM12",
    [int]$Baudrate = 230400
)
. "$PSScriptRoot\..\ShotLib.ps1"
Use-ShotInstance

$serial = (Get-Content "$PSScriptRoot\..\..\..\example_project\example.mcuv" -Raw | ConvertFrom-Json).machine.viewer_probe_serial
$dialog = @(214, 193, 898, 677)
# the blue "Done" button of the window - the same place is dark plot margin while it is closed
$isOpen = { $c = Get-ShotPixel 600 848; $c[2] -gt 90 -and $c[2] -gt $c[0] + 50 }
$hasFailed = { Test-ShotRegion 424 504 120 12 { param($c) $c[0] -gt 180 -and $c[1] -lt 70 } }          # red status text
$isDetected = { Test-ShotRegion 432 556 8 12 { param($c) ($c[0] + $c[1] + $c[2]) -gt 450 } }           # "Max variables" with two digits

Show-ShotVarViewer
try {
    Invoke-Mcp "set_debug_probe" @{ type = "serial"; serial_number = $Port } | Out-Null
    Invoke-Mcp "configure_probe" @{ baudrate = $Baudrate } | Out-Null

    Open-ShotAcquisitionSettings
    Wait-Shot $isOpen "the acquisition settings"
    Clear-ShotHover
    if (& $hasFailed) { throw "the status of an earlier detection is still shown - restart the instance" }
    Save-Shot "SerialDriver" -Crop $dialog

    Invoke-ShotClick 1021 484            # Detect serial
    Wait-Shot { (& $hasFailed) -or (& $isDetected) } "the result of the serial detection"
    Clear-ShotHover
    if (& $isDetected) { Save-Shot "SerialDriverDetected" -Crop $dialog } else { Write-Warning "serial driver not detected - SerialDriverDetected not captured" }
    Close-ShotDialog
} finally {
    Invoke-Mcp "set_debug_probe" @{ type = "stlink"; serial_number = $serial; speed_khz = 10000; mode = "normal"; keep_connection = 1 } | Out-Null
}
