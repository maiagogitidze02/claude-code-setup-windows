# PostToolUse: Edit|Write — auto-format by extension
$file = $env:CLAUDE_TOOL_FILE_PATH
if (-not $file) { exit 0 }

try {
    if ($file -match '\.(js|ts|jsx|tsx|json|css|html)$') {
        npx prettier --write "$file" 2>$null
    } elseif ($file -match '\.py$') {
        black "$file" 2>$null
    } elseif ($file -match '\.go$') {
        gofmt -w "$file" 2>$null
    }
} catch {}
exit 0
