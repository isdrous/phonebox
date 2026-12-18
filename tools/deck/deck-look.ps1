# Lets the Deck theme draw the whole panel: turns off the glass widget style (and the corner radius that came with
# it) and the album-art background tint in %APPDATA%\PhoneBox\config.json, after a backup. Restarts the agent.
$ErrorActionPreference = 'Stop'
$cfg = Join-Path $env:APPDATA 'PhoneBox\config.json'
$app = Join-Path $env:LOCALAPPDATA 'PhoneBox\app\PhoneBoxAgent.exe'
$backup = Join-Path ([Environment]::GetFolderPath('MyDocuments')) ("Claude\Backups\PhoneBox-config-" + (Get-Date -Format 'yyyy-MM-dd_HHmm') + '.json')

Get-Process PhoneBoxAgent -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
Copy-Item $cfg $backup
Write-Host "Backup: $backup"

$text = [IO.File]::ReadAllText($cfg)
$text = [regex]::Replace($text, '"style"\s*:\s*"glass"\s*,\s*', '')
$text = [regex]::Replace($text, ',\s*"radius"\s*:\s*3(\s*[}\r\n])', '$1')
$text = [regex]::Replace($text, '"radius"\s*:\s*3\s*,\s*', '')
$text = [regex]::Replace($text, '("artTint"\s*:\s*)true', '${1}false')
[IO.File]::WriteAllText($cfg, $text, (New-Object Text.UTF8Encoding $false))
Write-Host 'Glass style, radius 3 and album-art tint turned off'

Start-Process $app
Write-Host 'PhoneBox agent started'
