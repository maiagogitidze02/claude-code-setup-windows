# Session Metrics Viewer (Windows PowerShell 5.1)
# Usage: powershell -File session-metrics.ps1 [days]
# Shows session counts and patterns from JSONL metrics written by
# hooks\scripts\session-metrics-stop.ps1

param(
    [int]$Days = 7
)

$metricsDir = Join-Path $env:USERPROFILE ".claude\metrics"

Write-Output "=== Claude Code Session Metrics (last $Days days) ==="
Write-Output ""

if (-not (Test-Path $metricsDir)) {
    Write-Output "No metrics found. Sessions are tracked automatically."
    exit 0
}

Write-Output "Sessions per day:"
$files = Get-ChildItem -Path $metricsDir -Filter "sessions-*.jsonl" -File -ErrorAction SilentlyContinue
foreach ($file in $files) {
    $month = $file.BaseName -replace '^sessions-', ''
    $count = (Get-Content $file.FullName | Measure-Object -Line).Lines
    Write-Output "  $month`: $count sessions"
}

Write-Output ""
Write-Output "Recent sessions:"
$latest = $files | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($latest) {
    $lines = Get-Content $latest.FullName -Tail 5
    foreach ($line in $lines) {
        try {
            $obj = $line | ConvertFrom-Json
            $dir = Split-Path -Leaf $obj.cwd
            Write-Output "  $($obj.timestamp) - $dir"
        } catch {}
    }
}

Write-Output ""

# Governance events, if any
$govDir = Join-Path $env:USERPROFILE ".claude\audit-logs"
if (Test-Path $govDir) {
    $govFiles = Get-ChildItem -Path $govDir -Filter "governance-*.log" -File -ErrorAction SilentlyContinue
    if ($govFiles) {
        $allLines = $govFiles | Get-Content
        $govCount = ($allLines | Measure-Object).Count
        if ($govCount -gt 0) {
            Write-Output "Governance alerts: $govCount total"
            Write-Output "Recent:"
            $allLines | Select-Object -Last 3 | ForEach-Object { Write-Output "  $_" }
        }
    }
}
