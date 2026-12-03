# PostToolUse: Edit|Write — warns about likely secrets left in plain source
$file = $env:CLAUDE_TOOL_FILE_PATH
if (-not $file -or -not (Test-Path $file)) { exit 0 }

$pattern = '(password|passwd|secret|api_key|apikey|api_secret|access_key|access_token|auth_token|private_key|client_secret|db_password|database_url|connection_string|jwt_secret|encryption_key|signing_key|webhook_secret)\s*[=:]\s*[''"`][^''"`]{8,}'

$found = Select-String -Path $file -Pattern $pattern -AllMatches -ErrorAction SilentlyContinue
if ($found) {
    Write-Error "=== SECURITY ALERT ==="
    Write-Error "Potential secret in: $file"
    $found | Select-Object -First 5 | ForEach-Object { Write-Error "  line $($_.LineNumber): $($_.Line.Trim())" }
    Write-Error "=== Move to .env ==="
    exit 1
}
exit 0
