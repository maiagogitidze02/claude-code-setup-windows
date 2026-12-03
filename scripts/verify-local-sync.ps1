# verify-local-sync.ps1 (Windows PowerShell 5.1)
# Byte-level drift detector between a local %USERPROFILE%\.claude\ directory
# and this repo. Normalises CRLF -> LF before hashing so line-ending
# differences don't produce false positives.
#
# Usage:
#   powershell -File verify-local-sync.ps1 [-RepoPath <path>] [-LocalClaudeDir <path>] [-FixPush]
#
# Exit codes:
#   0 -- clean, no drift detected
#   1 -- drift detected (MISSING_IN_REPO, MISSING_IN_LOCAL, or CONTENT_DIFFER)

param(
    [string]$RepoPath = ".",
    [string]$LocalClaudeDir = (Join-Path $env:USERPROFILE ".claude"),
    [switch]$FixPush
)

$RepoPath = (Resolve-Path $RepoPath).Path.TrimEnd('\')
$LocalClaudeDir = $LocalClaudeDir.TrimEnd('\')

$comparePaths = @("commands", "rules", "hooks", "scripts", "archive", "templates", "install.ps1", "README.md", "LICENSE", "CHANGELOG.md", "SECURITY.md")

$skipPatterns = @("node_modules", "__pycache__", ".pytest_cache", ".venv", "*.egg-info", "dist", "build", ".next", "*.backup-*", "*.pyc", "*.log", ".DS_Store", "package-lock.json")

function Test-ShouldSkip {
    param($Rel)
    foreach ($pat in $skipPatterns) {
        if ($Rel -like "*$pat*") { return $true }
    }
    return $false
}

function Get-FileHashNormalized {
    param($Path)
    $content = [System.IO.File]::ReadAllText($Path) -replace "`r", ""
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($content)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return [System.BitConverter]::ToString($sha.ComputeHash($bytes)).Replace("-", "").ToLower()
    } finally { $sha.Dispose() }
}

function Get-LeafFiles {
    param($Base, $RelRoot)
    $full = Join-Path $Base $RelRoot
    if (-not (Test-Path $full)) { return @() }
    if ((Get-Item $full).PSIsContainer -eq $false) { return @($RelRoot) }
    Get-ChildItem -Path $full -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
        $rel = "$RelRoot\" + $_.FullName.Substring($full.Length + 1)
        if (-not (Test-ShouldSkip $rel)) { $rel }
    }
}

$missingInRepo = New-Object System.Collections.Generic.List[string]
$missingInLocal = New-Object System.Collections.Generic.List[string]
$contentDiffer = New-Object System.Collections.Generic.List[string]
$fixCommands = New-Object System.Collections.Generic.List[string]

foreach ($path in $comparePaths) {
    $repoFull = Join-Path $RepoPath $path
    $localFull = Join-Path $LocalClaudeDir $path
    $repoExists = Test-Path $repoFull
    $localExists = Test-Path $localFull

    if (-not $repoExists -and -not $localExists) { continue }

    if (-not $repoExists -and $localExists) {
        $missingInRepo.Add($path)
        if ($FixPush) { $fixCommands.Add("Copy-Item -Recurse -Force `"$localFull`" `"$repoFull`"") }
        continue
    }
    if ($repoExists -and -not $localExists) {
        $missingInLocal.Add($path)
        continue
    }

    foreach ($rel in (Get-LeafFiles $RepoPath $path)) {
        if (-not $rel -or (Test-ShouldSkip $rel)) { continue }
        $repoFile = Join-Path $RepoPath $rel
        $localFile = Join-Path $LocalClaudeDir $rel

        if (-not (Test-Path $localFile)) { $missingInLocal.Add($rel); continue }

        if ((Get-FileHashNormalized $repoFile) -ne (Get-FileHashNormalized $localFile)) {
            $contentDiffer.Add($rel)
            if ($FixPush) {
                $dir = Split-Path -Parent $repoFile
                $fixCommands.Add("New-Item -ItemType Directory -Force `"$dir`" | Out-Null; Copy-Item -Force `"$localFile`" `"$repoFile`"")
            }
        }
    }

    foreach ($rel in (Get-LeafFiles $LocalClaudeDir $path)) {
        if (-not $rel -or (Test-ShouldSkip $rel)) { continue }
        $repoFile = Join-Path $RepoPath $rel
        if (-not (Test-Path $repoFile)) {
            $missingInRepo.Add($rel)
            if ($FixPush) {
                $localFile = Join-Path $LocalClaudeDir $rel
                $dir = Split-Path -Parent $repoFile
                $fixCommands.Add("New-Item -ItemType Directory -Force `"$dir`" | Out-Null; Copy-Item -Force `"$localFile`" `"$repoFile`"")
            }
        }
    }
}

Write-Output ""
Write-Output "=== verify-local-sync.ps1 ==="
Write-Output "  Repo : $RepoPath"
Write-Output "  Local: $LocalClaudeDir"
Write-Output ""

$totalDrift = $missingInRepo.Count + $missingInLocal.Count + $contentDiffer.Count

Write-Output "MISSING_IN_REPO  ($($missingInRepo.Count) files)"
foreach ($f in $missingInRepo) { Write-Output "  - $f" }

Write-Output ""
Write-Output "MISSING_IN_LOCAL ($($missingInLocal.Count) files)"
foreach ($f in $missingInLocal) { Write-Output "  - $f" }

Write-Output ""
Write-Output "CONTENT_DIFFER   ($($contentDiffer.Count) files)"
foreach ($f in $contentDiffer) { Write-Output "  - $f" }

Write-Output ""
if ($totalDrift -eq 0) {
    Write-Output "Result: CLEAN -- repo and local are in sync."
} else {
    Write-Output "Result: DRIFT DETECTED -- $totalDrift file(s) differ."
}

if ($FixPush -and $fixCommands.Count -gt 0) {
    Write-Output ""
    Write-Output "=== -FixPush dry-run (no files were copied) ==="
    Write-Output "Run the following commands to copy local -> repo:"
    Write-Output ""
    foreach ($cmd in $fixCommands) { Write-Output "  $cmd" }
}

Write-Output ""
if ($totalDrift -gt 0) { exit 1 } else { exit 0 }
