$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$target = Join-Path $env:LOCALAPPDATA 'Programs\TRAME Math'
if (!(Test-Path -LiteralPath (Join-Path $target '.installed'))) { exit 1 }
if ([System.Windows.Forms.MessageBox]::Show('Remove TRAME Math? Your worksheets in the user workspace will be retained.','TRAME Math','YesNo','Question') -ne 'Yes') { exit 0 }
if (Get-Process tramemath -ErrorAction SilentlyContinue) { [System.Windows.Forms.MessageBox]::Show('Close TRAME Math first.'); exit 1 }
Set-Location $env:TEMP
Remove-Item -LiteralPath $target -Recurse -Force
Remove-Item -LiteralPath (Join-Path ([Environment]::GetFolderPath('Programs')) 'TRAME Math.lnk') -ErrorAction SilentlyContinue
Remove-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\TRAME Math' -Recurse -ErrorAction SilentlyContinue
[System.Windows.Forms.MessageBox]::Show('TRAME Math has been removed.')
