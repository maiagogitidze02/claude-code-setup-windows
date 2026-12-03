# Backup Cleanup Script (Windows PowerShell 5.1)
# Usage: powershell -File cleanup-backups.ps1 [days]
# Removes backup files older than N days (default: 7)

param(
    [int]$Days = 7
)

$backupDir = Join-Path $env:USERPROFILE ".claude\file-backups"

if (-not (Test-Path $backupDir)) {
    Write-Output "No backup directory found. Nothing to clean."
    exit 0
}

$before = Get-ChildItem -Path $backupDir -Filter "*.bak" -Recurse -File -ErrorAction SilentlyContinue
$totalBefore = $before.Count
$sizeBefore = "{0:N2} MB" -f (($before | Measure-Object -Property Length -Sum).Sum / 1MB)

Write-Output "=== Backup Cleanup ==="
Write-Output "Directory: $backupDir"
Write-Output "Current: $totalBefore files ($sizeBefore)"
Write-Output "Removing files older than $Days days..."
Write-Output ""

$cutoff = (Get-Date).AddDays(-$Days)
$toDelete = $before | Where-Object { $_.LastWriteTime -lt $cutoff }
$deleted = 0
foreach ($f in $toDelete) {
    try { Remove-Item $f.FullName -Force -ErrorAction Stop; $deleted++ } catch {}
}

# Remove empty date directories
Get-ChildItem -Path $backupDir -Directory -Recurse -ErrorAction SilentlyContinue |
    Sort-Object FullName -Descending |
    Where-Object { (Get-ChildItem $_.FullName -Force | Measure-Object).Count -eq 0 } |
    ForEach-Object { Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue }

$after = Get-ChildItem -Path $backupDir -Filter "*.bak" -Recurse -File -ErrorAction SilentlyContinue
$totalAfter = $after.Count
$sizeAfter = "{0:N2} MB" -f (($after | Measure-Object -Property Length -Sum).Sum / 1MB)

Write-Output "Deleted: $deleted files"
Write-Output "Remaining: $totalAfter files ($sizeAfter)"

# Also clean old audit logs (older than 30 days)
$auditDir = Join-Path $env:USERPROFILE ".claude\audit-logs"
if (Test-Path $auditDir) {
    $auditCutoff = (Get-Date).AddDays(-30)
    $auditFiles = Get-ChildItem -Path $auditDir -Filter "*.log" -File -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -lt $auditCutoff }
    $auditDeleted = 0
    foreach ($f in $auditFiles) {
        try { Remove-Item $f.FullName -Force -ErrorAction Stop; $auditDeleted++ } catch {}
    }
    if ($auditDeleted -gt 0) {
        Write-Output ""
        Write-Output "Also cleaned $auditDeleted old audit logs (30+ days)"
    }
}

Write-Output ""
Write-Output "Done."
