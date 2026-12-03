# PreToolUse: Bash|Write|Edit — audit logger
$LogDir = Join-Path $env:USERPROFILE ".claude\audit-logs"
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$logFile = Join-Path $LogDir "audit-$(Get-Date -Format 'yyyy-MM-dd').log"
try {
    "[$timestamp] TOOL=$env:CLAUDE_TOOL_NAME" | Add-Content -Path $logFile -ErrorAction Stop
} catch {}
exit 0
