# PreToolUse: Bash — launches "npm/pnpm/yarn/bun (run) dev" in its own visible
# PowerShell window instead of blocking the foreground session (tmux equivalent).
$cmd = $env:CLAUDE_TOOL_INPUT
if ($cmd -match '^(npm|pnpm|yarn|bun) (run )?dev$') {
    $dirName = (Split-Path -Leaf (Get-Location)) -replace '[^a-zA-Z0-9]', '_'
    $title = "dev-$dirName"
    Start-Process powershell.exe -ArgumentList @(
        "-NoLogo", "-NoExit", "-Command",
        "`$host.UI.RawUI.WindowTitle = '$title'; $cmd"
    )
    Write-Error "Dev server started in a new PowerShell window: $title"
    exit 2
}
exit 0
