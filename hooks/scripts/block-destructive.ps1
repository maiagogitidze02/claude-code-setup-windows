# PreToolUse: Bash — blocks catastrophic commands before they run
$cmd = $env:CLAUDE_TOOL_INPUT
$patterns = @(
    'git push --force', 'git push -f ', 'git reset --hard',
    'DROP TABLE', 'DROP DATABASE', 'TRUNCATE TABLE',
    'rm -rf /', 'rm -rf \*',
    'Remove-Item .* -Recurse .* -Force .* C:\\\\?\s*$'
)

$blocked = $false
foreach ($p in $patterns) {
    if ($cmd -imatch $p) { $blocked = $true; break }
}

if ($blocked) {
    Write-Error "GOVERNANCE: Destructive command detected"
    $logDir = Join-Path $env:USERPROFILE ".claude\audit-logs"
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    try {
        "[$timestamp] BLOCKED: $cmd" | Add-Content -Path (Join-Path $logDir "governance-$(Get-Date -Format 'yyyy-MM-dd').log") -ErrorAction Stop
    } catch {}
    exit 2
}
exit 0
