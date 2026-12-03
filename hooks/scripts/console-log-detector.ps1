# PostToolUse: Edit|Write — warns when console.log/warn/error is left in prod-shaped JS/TS files
$file = $env:CLAUDE_TOOL_FILE_PATH
if (-not $file -or -not (Test-Path $file)) { exit 0 }

if ($file -notmatch '\.(js|ts|jsx|tsx)$') { exit 0 }
if ($file -match '\.(test|spec|config)\.') { exit 0 }
if ($file -match '(__tests__|__mocks__|scripts[\\/])') { exit 0 }

$found = Select-String -Path $file -Pattern 'console\.(log|warn|error)' -ErrorAction SilentlyContinue | Select-Object -First 5
if ($found) {
    Write-Warning "console.log found in $file"
    $found | ForEach-Object { Write-Warning "  line $($_.LineNumber): $($_.Line.Trim())" }
}
exit 0
