# Right-click in the empty part of the variable table -> New -> Variable - VariableViewer/images/AddVariable.png
. "$PSScriptRoot\..\ShotLib.ps1"
Use-ShotInstance

Invoke-ShotClick 190 616 -Right -WaitMs 600
Invoke-ShotHover 237 628 -Hold 20 -WaitMs 800      # "New" opens its submenu
# hover "Variable" - a mouse highlight instead of the keyboard nav frame
Save-ShotWhen "AddVariable" 375 622 { param($c) Test-ShotBlue $c } { Invoke-ShotHover 335 629 -Hold 40 -WaitMs 300 }
Close-ShotDialog
Close-ShotDialog
# the hover above queues many frames - the next script may only click once the menu is really gone
Wait-Shot { -not (Test-ShotBlue (Get-ShotPixel 375 622)) } "the context menu to close"
