# Shows each Claude Code chat's title on the phone (claude.shareSessionTitles), after a backup of
# %APPDATA%\PhoneBox\config.json, and restarts the agent.
$ErrorActionPreference = 'Stop'
$cfg = Join-Path $env:APPDATA 'PhoneBox\config.json'
$app = Join-Path $env:LOCALAPPDATA 'PhoneBox\app\PhoneBoxAgent.exe'
$backup = Join-Path ([Environment]::GetFolderPath('MyDocuments')) ("Claude\Backups\PhoneBox-config-" + (Get-Date -Format 'yyyy-MM-dd_HHmmss') + '.json')

Get-Process PhoneBoxAgent -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
Copy-Item $cfg $backup
Write-Host "Backup: $backup"

$text = [IO.File]::ReadAllText($cfg)
$pattern = '("claude"\s*:\s*\{[^}]*?"shareSessionTitles"\s*:\s*)false'
if ($text -notmatch $pattern) { Write-Host 'Claude session titles were already on' }
else {
  $text = [regex]::Replace($text, $pattern, '${1}true', 1)
  [IO.File]::WriteAllText($cfg, $text, (New-Object Text.UTF8Encoding $false))
  Write-Host 'Claude session titles: on'
}

Start-Process $app
Write-Host 'PhoneBox agent started'
