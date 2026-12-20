' Keeps Claude Code's sign-in token fresh for PhoneBox's Claude quota card, without using any quota:
' "claude mcp list" only checks the MCP servers, and on the way Claude Code renews an expired token in
' %USERPROFILE%\.claude\.credentials.json. Run hidden (no window) by the "PhoneBox - Claude token" scheduled task.
Set sh = CreateObject("WScript.Shell")
cmd = """" & sh.ExpandEnvironmentStrings("%APPDATA%") & "\npm\claude.cmd"" mcp list"
sh.Run "cmd /c " & cmd & " >nul 2>&1", 0, True
