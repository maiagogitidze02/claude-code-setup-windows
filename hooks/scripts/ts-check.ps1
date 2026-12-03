# PostToolUse: Edit|Write — surfaces tsc errors touching the just-edited file
$file = $env:CLAUDE_TOOL_FILE_PATH
if (-not $file -or $file -notmatch '\.(ts|tsx)$') { exit 0 }

$dir = Split-Path -Parent $file
$tsconfig = $null
$cur = $dir
for ($i = 0; $i -lt 15; $i++) {
    $candidate = Join-Path $cur "tsconfig.json"
    if (Test-Path $candidate) { $tsconfig = $candidate; break }
    $parent = Split-Path -Parent $cur
    if (-not $parent -or $parent -eq $cur) { break }
    $cur = $parent
}

if ($tsconfig) {
    Push-Location (Split-Path -Parent $tsconfig)
    try {
        $fileName = Split-Path -Leaf $file
        $output = npx tsc --noEmit --pretty 2>&1
        $output | Select-String -Pattern ([regex]::Escape($fileName)) -Context 0, 2 |
            Select-Object -First 10 | ForEach-Object { Write-Error $_.ToString() }
    } finally {
        Pop-Location
    }
}
exit 0
