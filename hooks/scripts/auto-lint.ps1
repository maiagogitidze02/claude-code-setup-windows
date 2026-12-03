# PostToolUse: Edit|Write — auto-lint by extension
$file = $env:CLAUDE_TOOL_FILE_PATH
if (-not $file) { exit 0 }

try {
    if ($file -match '\.(js|ts|jsx|tsx)$') {
        npx eslint "$file" --fix 2>$null
    } elseif ($file -match '\.py$') {
        pylint "$file" 2>$null
    }
} catch {}
exit 0
