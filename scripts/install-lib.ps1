# install-lib.ps1 (Windows PowerShell 5.1)
# Shared helpers, ported from install-lib.sh. Dot-source this file; do not run directly.
#   . .\scripts\install-lib.ps1

# Populates and returns an array of @{ Src = ...; Dst = ... } pairs.
# Requires: $ScriptDir, $ClaudeDir to be set by the caller.
function Get-InstallFileList {
    param($ScriptDir, $ClaudeDir)

    $pairs = New-Object System.Collections.Generic.List[object]

    # rules\*.md
    Get-ChildItem -Path (Join-Path $ScriptDir "rules") -Filter "*.md" -File -ErrorAction SilentlyContinue |
        ForEach-Object { $pairs.Add(@{ Src = $_.FullName; Dst = Join-Path $ClaudeDir "rules\$($_.Name)" }) }

    # commands\setup.md
    $setupSrc = Join-Path $ScriptDir "commands\setup.md"
    if (Test-Path $setupSrc) {
        $pairs.Add(@{ Src = $setupSrc; Dst = Join-Path $ClaudeDir "commands\setup.md" })
    }

    # commands\setup-phases\*.md
    Get-ChildItem -Path (Join-Path $ScriptDir "commands\setup-phases") -Filter "*.md" -File -ErrorAction SilentlyContinue |
        ForEach-Object { $pairs.Add(@{ Src = $_.FullName; Dst = Join-Path $ClaudeDir "commands\setup-phases\$($_.Name)" }) }

    # scripts\*.ps1 and *.mjs
    Get-ChildItem -Path (Join-Path $ScriptDir "scripts") -Include "*.ps1", "*.mjs" -File -ErrorAction SilentlyContinue |
        ForEach-Object { $pairs.Add(@{ Src = $_.FullName; Dst = Join-Path $ClaudeDir "scripts\$($_.Name)" }) }

    # archive\bootstrap-templates (recursive) - v0.4+ layout
    $archiveDir = Join-Path $ScriptDir "archive\bootstrap-templates"
    if (Test-Path $archiveDir) {
        Get-ChildItem -Path $archiveDir -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
            $rel = $_.FullName.Substring($archiveDir.Length + 1)
            $pairs.Add(@{ Src = $_.FullName; Dst = Join-Path $ClaudeDir "archive\bootstrap-templates\$rel" })
        }
    }

    # Legacy bootstrap-templates (pre-v0.4) - kept for backward compat
    $legacyDir = Join-Path $ScriptDir "bootstrap-templates"
    if (Test-Path $legacyDir) {
        Get-ChildItem -Path $legacyDir -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
            $rel = $_.FullName.Substring($legacyDir.Length + 1)
            $pairs.Add(@{ Src = $_.FullName; Dst = Join-Path $ClaudeDir "bootstrap-templates\$rel" })
        }
    }

    return $pairs
}

# Writes the install manifest to $ManifestFile (just a basename, resolved under .claude\).
# Requires: $Version, $GitHash, $ScriptDir, $ManifestFile, $Pairs (from Get-InstallFileList)
function Write-InstallManifest {
    param($Version, $GitHash, $ScriptDir, $ManifestFile, $Pairs)

    $timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    $homeRoot = $env:USERPROFILE
    $relFiles = $Pairs | ForEach-Object {
        $dst = $_.Dst
        if ($dst.StartsWith($homeRoot)) { $dst.Substring($homeRoot.Length + 1) } else { $dst }
    }

    $manifestBasename = Split-Path -Leaf $ManifestFile
    $manifestPath = Join-Path $homeRoot ".claude\$manifestBasename"

    $manifest = [ordered]@{
        version      = $Version
        git_commit   = $GitHash
        installed_at = $timestamp
        source_path  = $ScriptDir
        files        = @($relFiles)
    }

    $manifest | ConvertTo-Json -Depth 5 | Set-Content -Path $manifestPath
    Write-Output "Manifest written: $manifestPath"
}
