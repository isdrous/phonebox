# Dashboard page: its Shortcuts widget in 4 columns (3 rows of 4 instead of 4 rows of 3), so each key is bigger.
# Edits %APPDATA%\PhoneBox\config.json after a backup and restarts the agent.
param([int]$Columns = 4)
$ErrorActionPreference = 'Stop'
$cfg = Join-Path $env:APPDATA 'PhoneBox\config.json'
$app = Join-Path $env:LOCALAPPDATA 'PhoneBox\app\PhoneBoxAgent.exe'
$backup = Join-Path ([Environment]::GetFolderPath('MyDocuments')) ("Claude\Backups\PhoneBox-config-" + (Get-Date -Format 'yyyy-MM-dd_HHmmss') + '.json')

Get-Process PhoneBoxAgent -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
Copy-Item $cfg $backup
Write-Host "Backup: $backup"

$text = [IO.File]::ReadAllText($cfg)
$start = $text.IndexOf('"id": "dashboard"')
if ($start -lt 0) { throw 'Dashboard page not found' }
$pattern = '("type"\s*:\s*"shortcuts"[\s\S]*?"columns"\s*:\s*)\d+'
$m = [regex]::new($pattern).Match($text, $start)
if (-not $m.Success) { throw 'Shortcuts widget on the dashboard page not found' }
$text = $text.Substring(0, $m.Index) + $m.Groups[1].Value + $Columns + $text.Substring($m.Index + $m.Length)
# icons only (no names under them), unless the widget already says either way
$end = $text.IndexOf('}', $m.Index)
if ($text.Substring($m.Index, $end - $m.Index) -notmatch '"showLabel"') {
  $at = $m.Index + $m.Groups[1].Value.Length + "$Columns".Length
  $text = $text.Substring(0, $at) + ', "showLabel": false' + $text.Substring($at)
}
[IO.File]::WriteAllText($cfg, $text, (New-Object Text.UTF8Encoding $false))
Write-Host "Dashboard shortcuts: $Columns columns"

Start-Process $app
Write-Host 'PhoneBox agent started'
