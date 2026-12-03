# PostToolUse: Edit|Write — timestamped backup copy before/after each edit
$file = $env:CLAUDE_TOOL_FILE_PATH
if (-not $file -or -not (Test-Path $file)) { exit 0 }

$backupDir = Join-Path $env:USERPROFILE ".claude\file-backups\$(Get-Date -Format 'yyyy-MM-dd')"
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
$safeName = $file -replace '[\\/:]', '_'
$timestamp = Get-Date -Format 'HHmmss'
try {
    Copy-Item -Path $file -Destination (Join-Path $backupDir "$safeName.$timestamp.bak") -ErrorAction Stop
} catch {}
exit 0
