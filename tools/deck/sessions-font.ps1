# Bigger text on the Sessions widget: its own font size (Appearance > Font size, 50-200%) and the List layout, so
# session names are not cut off. Edits %APPDATA%\PhoneBox\config.json after a backup and restarts the agent.
param([int]$Scale = 180)
$ErrorActionPreference = 'Stop'
$cfg = Join-Path $env:APPDATA 'PhoneBox\config.json'
$app = Join-Path $env:LOCALAPPDATA 'PhoneBox\app\PhoneBoxAgent.exe'
$backup = Join-Path ([Environment]::GetFolderPath('MyDocuments')) ("Claude\Backups\PhoneBox-config-" + (Get-Date -Format 'yyyy-MM-dd_HHmm') + '.json')

Get-Process PhoneBoxAgent -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
Copy-Item $cfg $backup
Write-Host "Backup: $backup"

$text = [IO.File]::ReadAllText($cfg)
$pattern = '("id"\s*:\s*"sessions"\s*,\s*"type"\s*:\s*"sessions"\s*,[^{}]*?"h"\s*:\s*\d+)(\s*)\}'
if ($text -notmatch $pattern) { throw 'Sessions widget not found (or it already has options/appearance)' }
$text = [regex]::Replace($text, $pattern, ('${1},${2}  "options": { "layout": "list" },${2}  "appearance": { "fontScale": ' + $Scale + ' }${2}}'), 1)
[IO.File]::WriteAllText($cfg, $text, (New-Object Text.UTF8Encoding $false))
Write-Host "Sessions: font $Scale%, list layout"

Start-Process $app
Write-Host 'PhoneBox agent started'
