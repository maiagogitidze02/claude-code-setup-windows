# Stop: any — appends a session metrics line (JSON Lines) for session-metrics.ps1
$metricsDir = Join-Path $env:USERPROFILE ".claude\metrics"
New-Item -ItemType Directory -Force -Path $metricsDir | Out-Null

$sessionId = [guid]::NewGuid().ToString("N").Substring(0, 8)
$record = [ordered]@{
    timestamp  = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    session_id = $sessionId
    cwd        = (Get-Location).Path
}

try {
    ($record | ConvertTo-Json -Compress) |
        Add-Content -Path (Join-Path $metricsDir "sessions-$(Get-Date -Format 'yyyy-MM').jsonl") -ErrorAction Stop
} catch {}
exit 0
