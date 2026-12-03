# Claude Code Setup — Windows

A ready-made [Claude Code](https://claude.com/claude-code) configuration for Windows (PowerShell 5.1): subagents, slash commands, rules, hooks, scripts, skills and settings.

## What's inside

| Folder / file | What it is |
|---|---|
| `agents/` | Subagents (research, data, code, security, maritime-logistics) |
| `commands/` | Slash commands, e.g. `/setup-AI-Pulse-Georgia`, `/new-project` |
| `rules/` | Global rules Claude follows: safety, scope control, testing, communication, language standards |
| `hooks/` | Example hooks (not wired in automatically — see `hooks/README.md`) |
| `scripts/` | Helper scripts |
| `skills/` | Skills, including Bank of Georgia and TBC Bank API guides |
| `settings.json`, `settings.local.json` | Claude Code settings |
| `mcp-servers.json` | MCP servers: sequential-thinking, playwright, context7 |

## How to use

1. Install Claude Code.
2. Back up your existing `%USERPROFILE%\.claude` folder.
3. Copy the folders you want from this repo into `%USERPROFILE%\.claude\`.
4. Restart Claude Code.

Review the rules, hooks and settings before copying them. They change how Claude behaves in every project.

## Credits

Parts of this setup come from other open-source projects. Thanks to their authors:

- Rules, `/setup` commands and hooks — [tornikebolokadze1-cyber/claude-code-setup](https://github.com/tornikebolokadze1-cyber/claude-code-setup)
- Subagents — [davila7/claude-code-templates](https://github.com/davila7/claude-code-templates) and [VoltAgent/awesome-claude-code-subagents](https://github.com/VoltAgent/awesome-claude-code-subagents)
- Georgian bank skills — [erekle1/georgian-payments-skill](https://github.com/erekle1/georgian-payments-skill)

Please check each original project for its license terms.
