# Installs the fork's agent over the PhoneBox one in %LOCALAPPDATA%\PhoneBox\app, after a backup:
#   - stops PhoneBoxAgent, copies the old app folder and config.json to Documents\Claude\Backups
#   - copies out\agent\* in, turns off automatic updates (they would put the upstream release back) and picks the Deck theme
#   - starts the agent again
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$app = Join-Path $env:LOCALAPPDATA 'PhoneBox\app'
$cfg = Join-Path $env:APPDATA 'PhoneBox\config.json'
$stamp = Get-Date -Format 'yyyy-MM-dd_HHmm'
$backup = Join-Path ([Environment]::GetFolderPath('MyDocuments')) "Claude\Backups\PhoneBox-$stamp"

Get-Process PhoneBoxAgent -ErrorAction SilentlyContinue | Stop-Process -Force
# wait until the exe can be opened for writing: Windows can hold it for a few seconds after the process ends
$exe = Join-Path $app 'PhoneBoxAgent.exe'
for ($i = 0; $i -lt 30; $i++) {
  Start-Sleep -Seconds 1
  try { [IO.File]::Open($exe, 'Open', 'ReadWrite', 'None').Dispose(); break } catch { }
}
New-Item -ItemType Directory -Force $backup | Out-Null
Copy-Item $app (Join-Path $backup 'app') -Recurse
Copy-Item $cfg (Join-Path $backup 'config.json')
Write-Host "Backup: $backup"

Copy-Item (Join-Path $repo 'out\agent\*') $app -Recurse -Force
Write-Host 'Agent replaced with the fork build'

$text = [IO.File]::ReadAllText($cfg)
$text = [regex]::Replace($text, '("updates"\s*:\s*\{[^}]*?"auto"\s*:\s*)true', '${1}false')
$text = [regex]::Replace($text, '("theme"\s*:\s*)"[^"]*"', '${1}"deck"', 1)
[IO.File]::WriteAllText($cfg, $text, (New-Object Text.UTF8Encoding $false))
Write-Host 'Config: automatic updates off, theme = deck'

Start-Process (Join-Path $app 'PhoneBoxAgent.exe')
Write-Host 'PhoneBox agent started'
