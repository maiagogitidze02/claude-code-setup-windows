# PostToolUse: Edit|Write — blocks writes to sensitive file types / SSH material
$file = $env:CLAUDE_TOOL_FILE_PATH
if (-not $file) { exit 0 }

if ($file -imatch '\.(env|pem|key|p12|pfx|jks|keystore|credentials|secret)$') {
    Write-Error "=== BLOCKED: Sensitive file type ==="
    exit 1
}
if ($file -imatch '(id_rsa|id_ed25519|\.ssh[\\/])') {
    Write-Error "=== BLOCKED: SSH file ==="
    exit 1
}
exit 0
