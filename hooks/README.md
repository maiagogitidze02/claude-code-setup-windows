# Hooks (Windows)

Windows PowerShell 5.1 port of the Linux/macOS `hooks/` setup. Claude Code hooks
are shell commands that run automatically on specific lifecycle events; on this
machine "shell command" means `powershell.exe`, not `bash`.

1. **`settings-hooks.json`** — the wired baseline (11 hooks, ready to merge into
   `%USERPROFILE%\.claude\settings.json`). Each entry calls a small dedicated
   script in `scripts\` rather than one giant escaped one-liner — easier to
   read, test standalone, and debug than inline JSON strings.
2. **`scripts\*.ps1`** — the actual hook logic, one file per hook. Run any of
   them directly (`powershell -File scripts\audit-log.ps1`) to test in isolation.
3. **`reference\`** — the original 20-hook gallery, unchanged from the Linux
   repo. These are **POSIX bash and not yet ported**; they need Git Bash or WSL
   to run as-is. None are auto-activated. Port one to PowerShell on the same
   pattern as `scripts\*.ps1` if you want to activate it here.

---

## Quick Start

Merge the baseline hooks into your settings (PowerShell, no `jq` needed):

```powershell
$settingsPath = "$env:USERPROFILE\.claude\settings.json"
$existing = Get-Content $settingsPath -Raw | ConvertFrom-Json
$new = Get-Content ".\hooks\settings-hooks.json" -Raw | ConvertFrom-Json

if (-not $existing.hooks) { $existing | Add-Member -MemberType NoteProperty -Name hooks -Value ([pscustomobject]@{}) }
foreach ($event in @("PreToolUse","PostToolUse","Stop")) {
    $existingList = @($existing.hooks.$event)
    $newList = @($new.hooks.$event)
    $existing.hooks | Add-Member -MemberType NoteProperty -Name $event -Value ($existingList + $newList) -Force
}
$existing | ConvertTo-Json -Depth 20 | Set-Content $settingsPath
```

---

## Baseline hooks

| # | Event | Matcher | Purpose | Script |
|---|-------|---------|---------|--------|
| 1 | `PreToolUse` | `Bash\|Write\|Edit` | Audit logger | `audit-log.ps1` |
| 2 | `PreToolUse` | `Bash` | Dev server launcher (new PS window, tmux equivalent) | `dev-server.ps1` |
| 3 | `PreToolUse` | `Bash` | Destructive command blocker | `block-destructive.ps1` |
| 4 | `PostToolUse` | `Edit\|Write` | Auto-format (Prettier/Black/gofmt) | `auto-format.ps1` |
| 5 | `PostToolUse` | `Edit\|Write` | Auto-lint (ESLint/Pylint) | `auto-lint.ps1` |
| 6 | `PostToolUse` | `Edit\|Write` | Secret detection | `secret-scan.ps1` |
| 7 | `PostToolUse` | `Edit\|Write` | Sensitive file guard | `sensitive-file-guard.ps1` |
| 8 | `PostToolUse` | `Edit\|Write` | Auto-backup | `auto-backup.ps1` |
| 9 | `PostToolUse` | `Edit\|Write` | console.log detector | `console-log-detector.ps1` |
| 10 | `PostToolUse` | `Edit\|Write` | TypeScript checker | `ts-check.ps1` |
| 11 | `Stop` | _(any)_ | Session metrics | `session-metrics-stop.ps1` |

There's no PowerShell/tmux equivalent for a detachable background session, so
`dev-server.ps1` opens the dev server in its own visible PowerShell window
titled `dev-<folder>` instead — close that window to stop the server.

---

## Differences from the Linux version

- Every hook resolves paths via `%USERPROFILE%\.claude` instead of `$HOME/.claude`.
- No `tmux` dependency — dev servers run in their own window (see above).
- No `md5sum` — session IDs use `[guid]::NewGuid()`.
- The Stop hook writes JSON via `ConvertTo-Json`, not manual string concatenation.
- `reference\` hooks are unported — see note above.

## Troubleshooting

**Hook seems to do nothing** — run its script directly and check for errors:
`powershell -NoProfile -File "%USERPROFILE%\.claude\hooks\scripts\<name>.ps1"`.

**Formatter/linter not running** — install: `npm install -g prettier eslint` or
`pip install black pylint`. All scripts swallow tool-missing errors so a
missing formatter never blocks Claude.

**`ExecutionPolicy` errors** — the hook commands already pass
`-ExecutionPolicy Bypass`, which only affects that one invocation and doesn't
change your machine's policy.
