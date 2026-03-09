---
name: vapor-squad
description: "Set up bradygaster/squad in any Git repository without committing Squad files. Use when users say 'hidden squad', 'vapor squad', 'local squad', 'squad without committing', 'use squad but don't track it', 'invisible squad', 'squad in .git/info/exclude', or want to use Squad on a repo they don't own or can't modify. Also use when users ask how to keep .squad/ out of version control. Do NOT use for normal Squad init (when committing .squad/ is fine) or for Squad usage after setup."
---

# Vapor Squad

Set up [bradygaster/squad](https://github.com/bradygaster/squad) in any Git repo so the
`.squad/` directory and all Squad-generated files are invisible to `git status`.

## Setup Workflow

1. Verify the target directory is a git repository
2. Choose the correct setup script based on the user's operating system:
   - **Windows:** `powershell -ExecutionPolicy Bypass -File "{skill_path}/scripts/setup_vapor_squad.ps1" [-RepoPath <repo-path>]`
   - **macOS / Linux:** `bash {skill_path}/scripts/setup_vapor_squad.sh [repo-path]`
3. The script handles everything: exclusions, init, tracked-file revert, untracked cleanup
4. Confirm `git status` is clean after setup

If the script fails or the user wants to understand the mechanism, read
`references/how-it-works.md` for the manual process and design rationale.

## After Setup

Tell the user:
- Squad is active locally — `.squad/` exists but git ignores it
- Open Copilot and say **"set up the team"** to propose agents
- The squad state survives across sessions but is per-clone (re-run on new clones)
- `squad upgrade` may need a re-run of the setup script to exclude new files

## Key Details

- **Mechanism:** `.git/info/exclude` — Git's per-repo local excludes, never committed
- **Idempotent:** Safe to run the setup script multiple times
- **Non-destructive:** Never modifies committed files; reverts any Squad init side-effects
- **Prerequisite:** `npm install -g @bradygaster/squad-cli` (script installs if missing)
