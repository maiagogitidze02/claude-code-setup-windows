# cleanup-plugin-cache.ps1 (Windows PowerShell 5.1)
# Removes stale temp_git_* directories from %USERPROFILE%\.claude\plugins\cache\
# These are leftover clones from failed or interrupted plugin installs.
#
# Safe to run: only deletes dirs whose name matches temp_git_<digits>_<alnum>.
# Does NOT touch actual installed plugins.
#
# Usage:
#   powershell -File cleanup-plugin-cache.ps1              # dry-run (default)
#   powershell -File cleanup-plugin-cache.ps1 -Execute      # actually delete
#
# Respects $env:CLAUDE_CONFIG_DIR (falls back to %USERPROFILE%\.claude).

param(
    [switch]$Execute
)

$configDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $env:USERPROFILE ".claude" }
$cacheDir = Join-Path $configDir "plugins\cache"

if (-not (Test-Path $cacheDir)) {
    Write-Output "Cache dir not found: $cacheDir"
    exit 0
}

$targets = Get-ChildItem -Path $cacheDir -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match '^temp_git_\d+_[A-Za-z0-9]+$' }

if ($targets.Count -eq 0) {
    Write-Output "No stale temp_git_* directories found. Clean already."
    exit 0
}

Write-Output "Found $($targets.Count) stale temp_git_* directories in ${cacheDir}:"
foreach ($t in $targets) {
    $sizeBytes = (Get-ChildItem $t.FullName -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    $sizeStr = "{0:N2} MB" -f ($sizeBytes / 1MB)
    "  {0,-45}  {1}" -f $t.Name, $sizeStr | Write-Output
}

if (-not $Execute) {
    Write-Output ""
    Write-Output "DRY-RUN. Re-run with -Execute to actually delete."
    exit 0
}

Write-Output ""
foreach ($t in $targets) {
    Remove-Item -Path $t.FullName -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Output "Removed $($targets.Count) directories."
