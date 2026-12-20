# Creates (or replaces) the "PhoneBox - Claude token" scheduled task: every 10 minutes, while you are logged on,
# runs claude-token-refresh.vbs hidden so PhoneBox's Claude quota card never shows an expired token.
# Remove it with: Unregister-ScheduledTask -TaskName 'PhoneBox - Claude token' -Confirm:$false
$ErrorActionPreference = 'Stop'
$vbs = Join-Path $PSScriptRoot 'claude-token-refresh.vbs'
$action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument ('"' + $vbs + '"')
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 10)
$logon = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable `
  -ExecutionTimeLimit (New-TimeSpan -Minutes 2) -MultipleInstances IgnoreNew
$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName 'PhoneBox - Claude token' -Action $action -Trigger $trigger, $logon -Settings $settings `
  -Principal $principal -Description 'Keeps the Claude Code sign-in token fresh for PhoneBox (claude mcp list; uses no quota).' -Force | Out-Null
Get-ScheduledTask -TaskName 'PhoneBox - Claude token' | Select-Object TaskName, State
