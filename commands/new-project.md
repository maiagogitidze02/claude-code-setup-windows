---
description: Scaffold a new project folder under D:\project from the konweir hub
argument-hint: <project-name> [short description]
---

Create a new project in `D:\project\$1`.

Steps:
1. If `D:\project\$1` already exists and is non-empty, stop and tell me — do not overwrite.
2. Create `D:\project\$1\` with these subfolders: `src\`, `data\`, `docs\`, `notes\`.
3. Create `D:\project\$1\CLAUDE.md` containing:
   - The project name and the description: "$2"
   - A note that it was scaffolded from the konweir hub (`D:\konweir`).
   - A reminder that the full agent team (research, data, code-writing, maritime-logistics-analyst) is available, and which agents likely fit this project.
   - "Respond in Georgian" preference.
4. Create a short `D:\project\$1\README.md` with the project name and description.
5. If `D:\konweir\templates\` contains a relevant template, offer to copy it in.
6. Briefly summarize what was created and suggest the first agent(s) to use for this project.

Keep everything consistent with the conventions in `D:\konweir\CLAUDE.md`.
