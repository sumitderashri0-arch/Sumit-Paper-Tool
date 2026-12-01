# Sumit Paper Tool - setup: checks PageMaker / MathType / Kruti Dev and puts a shortcut on the Desktop.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$Root = $PSScriptRoot
Get-ChildItem $Root -Recurse -File | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $Root 'scripts\lib\find-apps.ps1')
$pm = Find-PageMaker; $mt = Find-MathType; $kr = Test-KrutiFont

$desk = [Environment]::GetFolderPath('Desktop')
$ws = New-Object -ComObject WScript.Shell
$lnk = $ws.CreateShortcut((Join-Path $desk 'Sumit Paper Tool.lnk'))
$lnk.TargetPath = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$lnk.Arguments = "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$(Join-Path $Root 'PaperTool.ps1')`""
$lnk.WorkingDirectory = $Root
if ($pm) { $lnk.IconLocation = "$pm,0" }
$lnk.Description = 'Sumit Paper Tool - Hindi Maths MCQ to PageMaker'
$lnk.Save()

$ok = { param($b) if ($b) { 'OK' } else { 'NAHI MILA' } }
$msg = "Desktop par 'Sumit Paper Tool' shortcut ban gaya.`n`n" +
       "PageMaker 7.0 :  $(& $ok $pm)`n" +
       "MathType       :  $(& $ok $mt)`n" +
       "Kruti Dev 010  :  $(& $ok $kr)`n`n"
if ($pm -and $mt -and $kr) { $msg += "Sab taiyar hai! Tool kholiye aur 'Demo' dabakar try kijiye." ; $icon = 'Information' }
else { $msg += "Jo 'NAHI MILA' hai use install kijiye, phir Setup dobara chalaiye." ; $icon = 'Warning' }
[void][System.Windows.Forms.MessageBox]::Show($msg, 'Sumit Paper Tool - Setup', 'OK', $icon)
