# migrate-credentials.ps1 (Windows PowerShell 5.1)
# Migrates any plain-text credential files found in %USERPROFILE%\.claude\ or
# the project tree into a secrets-manager-backed env layout. Does NOT
# transmit secrets anywhere.
#
# What it does:
#   1. Scans for plain-text credential files:
#      - $CLAUDE_CONFIG_DIR\.credentials.json
#      - .\channels\**\.env (project-local)
#      - .\.env (project-local, not .env.example)
#   2. For each match:
#      a. Moves it to %USERPROFILE%\.config\claude-secrets\ (timestamped)
#      b. Extracts KEY=VALUE names into an .envrc template (for direnv)
#      c. Manual copy-paste into 1Password/Bitwarden/Windows Credential
#         Manager is on you — this script does NOT call those APIs
#   3. Reminds you to keep these patterns out of .gitignore-tracked files
#
# Safety:
#   - Dry-run by default (-Execute to apply)
#   - Never prints credential VALUES, only names
#
# Usage:
#   powershell -File migrate-credentials.ps1                # dry-run
#   powershell -File migrate-credentials.ps1 -Execute        # actually move files

param(
    [switch]$Execute,
    [string]$ProjectsRoot = $env:USERPROFILE
)

$configDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $env:USERPROFILE ".claude" }
$vaultDir = Join-Path $env:USERPROFILE ".config\claude-secrets"
$stamp = (Get-Date).ToUniversalTime().ToString("yyyyMMdd-HHmmss")

$matches = New-Object System.Collections.Generic.List[string]

# Check 1: .credentials.json (Claude Code OAuth / plugin auth)
$credFile = Join-Path $configDir ".credentials.json"
if (Test-Path $credFile) { $matches.Add($credFile) }

# Check 2: known Claude Code subpaths that commonly contain secrets
foreach ($sub in @("channels\telegram\.env", "channels\slack\.env", "channels\discord\.env", ".env", ".env.local")) {
    $p = Join-Path $configDir $sub
    if (Test-Path $p) { $matches.Add($p) }
}

# Check 3: scan project directory under $ProjectsRoot for .env files (depth <= 4)
if (Test-Path $ProjectsRoot) {
    Get-ChildItem -Path $ProjectsRoot -Recurse -File -Depth 4 -ErrorAction SilentlyContinue |
        Where-Object {
            ($_.Name -eq ".env" -or $_.Name -like ".env.*") -and
            $_.Name -ne ".env.example" -and
            $_.FullName -notmatch '\\(node_modules|\.git|\.venv|venv|Desktop)\\'
        } | ForEach-Object { $matches.Add($_.FullName) }
}

$matches = $matches | Select-Object -Unique

if ($matches.Count -eq 0) {
    Write-Output "No plain-text credential files found."
    exit 0
}

Write-Output "Found $($matches.Count) credential file(s):"
foreach ($m in $matches) {
    $size = (Get-Item $m -ErrorAction SilentlyContinue).Length
    Write-Output "  - $m ($size bytes)"
}

Write-Output ""
Write-Output "Migration plan:"
Write-Output "  Target vault: $vaultDir"
Write-Output "  Files will be moved with timestamped names."
Write-Output "  KEY names (not values) will be dumped to .\.envrc.template.$stamp"
Write-Output ""

if (-not $Execute) {
    Write-Output "DRY-RUN. Re-run with -Execute to actually migrate."
    Write-Output ""
    Write-Output "Post-migration manual steps (required):"
    Write-Output "  1. Review .envrc.template.$stamp and fill it in with real values."
    Write-Output "  2. Install direnv:  winget install direnv.direnv"
    Write-Output "  3. Copy to .envrc, run 'direnv allow .' (or use a Windows env-var manager)"
    Write-Output "  4. Add .envrc to .gitignore (it's already there via .env.* pattern)"
    Write-Output "  5. Verify each tool still works (claude, n8n, etc.)"
    Write-Output "  6. After 1 week of stable operation, delete $vaultDir"
    exit 0
}

New-Item -ItemType Directory -Force -Path $vaultDir | Out-Null

$templatePath = ".\.envrc.template.$stamp"
"# .envrc.template - fill in real values, then 'direnv allow'" | Set-Content $templatePath
"# Generated: $stamp" | Add-Content $templatePath
"" | Add-Content $templatePath

foreach ($m in $matches) {
    $baseName = Split-Path -Leaf $m
    $target = Join-Path $vaultDir "$baseName.$stamp.bak"

    $keys = @()
    if ($baseName -like "*.json") {
        try {
            $json = Get-Content $m -Raw | ConvertFrom-Json
            foreach ($prop in $json.PSObject.Properties) {
                if ($prop.Value -is [System.Management.Automation.PSCustomObject]) {
                    foreach ($nested in $prop.Value.PSObject.Properties) {
                        $keys += "$($prop.Name)_$($nested.Name)"
                    }
                } else {
                    $keys += $prop.Name
                }
            }
        } catch {}
    } else {
        $keys = Select-String -Path $m -Pattern '^[A-Za-z_][A-Za-z0-9_]*=' -ErrorAction SilentlyContinue |
            ForEach-Object { ($_.Line -split '=')[0] }
    }

    if ($keys.Count -gt 0) {
        "# from: $m" | Add-Content $templatePath
        foreach ($k in $keys) {
            "`$env:$k = `"REPLACE-ME`"" | Add-Content $templatePath
        }
        "" | Add-Content $templatePath
    }

    Move-Item -Path $m -Destination $target -Force
    Write-Output "  Moved: $m  ->  $target"
}

Write-Output ""
Write-Output "Env template: $templatePath"
Write-Output ""
Write-Output "Next steps:"
Write-Output "  1. Open $templatePath and fill in real values (from $vaultDir or your password manager)"
Write-Output "  2. Load it in your PowerShell profile, or migrate to direnv / a secrets manager"
Write-Output "  3. Verify tools still work, then delete $vaultDir after a week"
