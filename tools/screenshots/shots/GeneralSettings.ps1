# Settings -> General with an offline license, then with a seat license -
#   GeneralSettings/images/GeneralSettings.png, GeneralSettingsOfflineLicense.png, GeneralSettingsOnlineLicense.png
# The seat license only syncs with the seat server - "Take" is never pressed and auto take is off in the shot config.
# Its shot needs a free seat, otherwise there is no "Take" button to show and the old raw image is kept.
param(
    [string]$OfflineLicense = "D:\MCUViewer_test.lic",
    [string]$SeatLicense = "D:\MCUViewer_test_seat.lic"
)
. "$PSScriptRoot\..\ShotLib.ps1"
Use-ShotInstance

$dialog = @(214, 193, 898, 677)    # the General Settings window inside the screenshot
$config = Join-Path $env:LOCALAPPDATA "MCUViewer-docs\MCUViewer\config.json"
$startLicense = (Get-Content $config -Raw | ConvertFrom-Json).license.path
$startTitle = [ShotNative]::Title($script:ShotHwnd)

function Test-Button([int]$X, [int]$Y) { $c = Get-ShotPixel $X $Y; return ($c[2] -gt 90 -and $c[2] -gt $c[0] + 50) }

# the window title shows the plan of the license, a seat license without a seat runs as FREE
function Set-License([string]$Path, [string]$Title) {
    Invoke-ShotClick 700 596                  # license file field
    Set-ShotFieldText $Path
    Invoke-ShotClick 660 812 -WaitMs 100      # empty part of the window - leaving the field applies the path
    Wait-Shot { [ShotNative]::Title($script:ShotHwnd).StartsWith($Title) } "the license $Path"
}

# the Hardware ID field identifies this computer - it is replaced with a placeholder in the raw images
function Hide-HardwareId([string]$Name, [int]$Y) { Hide-ShotRegion $Name 206 $Y 610 22 -Text "XXXXX-XXXXX-XXXXX-XXXXX-XXXXX-XXXX" }

Open-ShotGeneralSettings
Wait-Shot { Test-Button 600 848 } "the general settings"
try {
    Set-License $OfflineLicense "MCUViewer ENTERPRISE"
    Clear-ShotHover
    Save-Shot "GeneralSettings" -Crop $dialog
    Hide-HardwareId "GeneralSettings" 548

    # the seat section makes the content longer than the window
    Set-License $SeatLicense "MCUViewer FREE"
    Invoke-ShotWheel 320 700 -Notches -30
    Wait-Shot { Test-Button 1033 768 } "the Sync button at the end of the window"
    # "Take" is shown until the server has answered, its timeout is 5 s
    $isFree = $true
    try { Wait-Shot { -not (Test-Button 1033 742) } "the Take button to disappear" 6000; $isFree = $false } catch { }
    if ($isFree) {
        Clear-ShotHover
        Save-Shot "GeneralSettingsOnlineLicense" -Crop $dialog
        Hide-HardwareId "GeneralSettingsOnlineLicense" 460
    } else {
        Write-Warning "all seats of $SeatLicense are in use - GeneralSettingsOnlineLicense was not taken"
    }
    Invoke-ShotWheel 320 700 -Notches 30
    Wait-Shot { Test-Button 1060 311 } "the window scrolled back to its start"
} finally {
    if (Test-Button 600 848) {
        Set-License $startLicense $startTitle
        Close-ShotDialog
    }
}
