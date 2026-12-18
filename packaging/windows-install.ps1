param([Parameter(Mandatory=$true)][string]$Payload)
$ErrorActionPreference = 'Stop'
$target = Join-Path $env:LOCALAPPDATA 'Programs\TRAME Math'
$stage = Join-Path (Split-Path -Parent $Payload) 'expanded'
$log = Join-Path $env:TEMP 'TRAME-Math-setup.log'
try {
  Start-Transcript -Path $log -Force | Out-Null
  if (Get-Process tramemath -ErrorAction SilentlyContinue) { throw 'Close TRAME Math before installing.' }
  Write-Host 'Extracting TRAME Math 0.9.1 ...'
  Expand-Archive -LiteralPath $Payload -DestinationPath $stage -Force
  $source = Join-Path $stage 'TRAME Math'
  if (!(Test-Path -LiteralPath (Join-Path $source 'tramemath.exe'))) { throw 'Invalid distribution archive.' }
  if ((Test-Path -LiteralPath $target) -and !(Test-Path -LiteralPath (Join-Path $target '.installed'))) { throw "Destination already exists without an installation marker: $target. Move that folder first." }
  New-Item -ItemType Directory -Path $target -Force | Out-Null
  New-Item -ItemType File -Path (Join-Path $target '.installed') -Force | Out-Null
  Get-ChildItem -LiteralPath $source -Force | Copy-Item -Destination $target -Recurse -Force
  $linkPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'TRAME Math.lnk'
  $shell = New-Object -ComObject WScript.Shell
  $link = $shell.CreateShortcut($linkPath)
  $link.TargetPath = Join-Path $target 'tramemath.exe'
  $link.WorkingDirectory = $target
  $link.IconLocation = "$($link.TargetPath),0"
  $link.Save()
  $reg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\TRAME Math'
  New-Item $reg -Force | Out-Null
  $uninstall = Join-Path $target 'uninstall.ps1'
  $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
  New-ItemProperty $reg DisplayName -Value 'TRAME Math' -Force | Out-Null
  New-ItemProperty $reg DisplayVersion -Value '0.9.1' -Force | Out-Null
  New-ItemProperty $reg Publisher -Value 'TRAMETOOLS' -Force | Out-Null
  New-ItemProperty $reg InstallLocation -Value $target -Force | Out-Null
  New-ItemProperty $reg DisplayIcon -Value $link.TargetPath -Force | Out-Null
  New-ItemProperty $reg UninstallString -Value ('"{0}" -NoProfile -ExecutionPolicy Bypass -File "{1}"' -f $ps,$uninstall) -Force | Out-Null
  New-ItemProperty $reg NoModify -PropertyType DWord -Value 1 -Force | Out-Null
  New-ItemProperty $reg NoRepair -PropertyType DWord -Value 1 -Force | Out-Null
  Remove-Item -LiteralPath $stage -Recurse -Force
  Write-Host 'Finished.'
  Stop-Transcript | Out-Null
  exit 0
} catch { Write-Host $_ -ForegroundColor Red; try { Stop-Transcript | Out-Null } catch {} ; exit 1 }
