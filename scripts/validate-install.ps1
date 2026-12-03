# validate-install.ps1 (Windows PowerShell 5.1)
# "doctor" health check for claude-code-setup installations.
# Flags: -Json (machine-readable), -VerboseChecks
# Exit: 0 if no FAIL, 1 if any FAIL found.

param(
    [switch]$Json,
    [switch]$VerboseChecks
)

$claudeDir = Join-Path $env:USERPROFILE ".claude"
$results = New-Object System.Collections.Generic.List[object]
$hasFail = $false

function Add-Result {
    param($Name, $Status, $Hint)
    $script:results.Add([pscustomobject]@{ name = $Name; status = $Status; hint = $Hint })
    if ($Status -eq "FAIL") { $script:hasFail = $true }
    if ($VerboseChecks -and -not $Json) {
        Write-Output "  [$Status] $Name - $Hint"
    }
}

# Check 1: manifest present
$installedVersion = "(not installed)"
$manifestPath = Join-Path $claudeDir ".installed-from.json"
if (Test-Path $manifestPath) {
    try {
        $m = Get-Content $manifestPath -Raw | ConvertFrom-Json
        $installedVersion = if ($m.version) { $m.version } else { "?" }
    } catch { $installedVersion = "?" }
    Add-Result "manifest" "OK" "version $installedVersion"
} else {
    Add-Result "manifest" "WARN" ".installed-from.json missing - run the restore steps to create it"
}

# Check 2: rule files present
$ruleCount = 0
$rulesDir = Join-Path $claudeDir "rules"
if (Test-Path $rulesDir) {
    $ruleCount = (Get-ChildItem -Path $rulesDir -Filter "*.md" -File -ErrorAction SilentlyContinue).Count
}
$minExpectedRules = 15
if ($ruleCount -ge $minExpectedRules) {
    Add-Result "rules_count" "OK" "$ruleCount rule files present"
} else {
    Add-Result "rules_count" "FAIL" "Only $ruleCount rule files present (expected >= $minExpectedRules) - re-run the restore"
}

# Check 3: setup.md entrypoint under 100 lines
$setupFile = Join-Path $claudeDir "commands\setup.md"
if (Test-Path $setupFile) {
    $lineCount = (Get-Content $setupFile | Measure-Object -Line).Lines
    if ($lineCount -le 100) {
        Add-Result "setup_md_size" "OK" "setup.md is $lineCount lines"
    } else {
        Add-Result "setup_md_size" "WARN" "setup.md has $lineCount lines (expected <=100); may have grown"
    }
} else {
    Add-Result "setup_md_size" "FAIL" "commands\setup.md not found - re-run the restore"
}

# Check 4: setup-phases all present
$phasesOk = $true
$missingPhases = @()
foreach ($phase in 0, 1, 2) {
    $pf = Join-Path $claudeDir "commands\setup-phases\phase-$phase.md"
    if (-not (Test-Path $pf)) {
        $phasesOk = $false
        $missingPhases += "phase-$phase.md"
    }
}
if ($phasesOk) {
    Add-Result "setup_phases" "OK" "phase-0.md phase-1.md phase-2.md all present"
} else {
    Add-Result "setup_phases" "FAIL" "Missing: $($missingPhases -join ' ') - re-run the restore"
}

# Check 5: settings.json has "hooks" key
$settingsFile = Join-Path $claudeDir "settings.json"
if (Test-Path $settingsFile) {
    $raw = Get-Content $settingsFile -Raw
    if ($raw -match '"hooks"') {
        Add-Result "hooks_merged" "OK" "settings.json contains a 'hooks' key"
    } else {
        Add-Result "hooks_merged" "WARN" "settings.json exists but has no 'hooks' key - see hooks\README.md"
    }
} else {
    Add-Result "hooks_merged" "WARN" "settings.json not found - hooks may not be configured"
}

# Check 6: plugin cache size warning (>5 GB)
$cacheDir = Join-Path $claudeDir "plugins\cache"
if (Test-Path $cacheDir) {
    $cacheBytes = (Get-ChildItem -Path $cacheDir -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    $cacheGbApprox = [math]::Round($cacheBytes / 1GB, 1)
    if ($cacheBytes -gt 5GB) {
        Add-Result "cache_size" "WARN" "Plugin cache is ~${cacheGbApprox}GB (>5GB) - consider running cleanup-plugin-cache.ps1"
    } else {
        Add-Result "cache_size" "OK" "Plugin cache size is within limits"
    }
} else {
    Add-Result "cache_size" "OK" "Plugin cache directory does not exist (nothing to warn about)"
}

# Check 7: no .credentials.json in .claude\ (security)
$credFile = Join-Path $claudeDir ".credentials.json"
if (Test-Path $credFile) {
    Add-Result "no_credentials_json" "FAIL" ".credentials.json found in .claude\ - remove or relocate it (security risk)"
} else {
    Add-Result "no_credentials_json" "OK" "No stray .credentials.json in .claude\"
}

# Output
if ($Json) {
    $results | ConvertTo-Json -Depth 5
} else {
    Write-Output "=== Claude Code Setup - Install Validation ==="
    Write-Output ""
    foreach ($r in $results) {
        "  {0,-24}  {1,-4}  {2}" -f $r.name, $r.status, $r.hint | Write-Output
    }
    Write-Output ""
    if ($hasFail) {
        Write-Output "Result: FAIL - one or more checks failed. See hints above."
    } else {
        Write-Output "Result: OK - all required checks passed."
    }
}

if ($hasFail) { exit 1 } else { exit 0 }
