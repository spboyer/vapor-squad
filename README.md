# Vapor Squad

A [GitHub Copilot custom skill](https://docs.github.com/en/copilot/customizing-copilot/copilot-extensibility-overview) that sets up [bradygaster/squad](https://github.com/bradygaster/squad) in any Git repository **without committing a single Squad file**.

Squad state lives locally in `.squad/` and related files, but is completely invisible to `git status`, `git diff`, and commits — perfect for repos you don't own, can't modify, or where a PR adding Squad files isn't appropriate.

## Installation

### Prerequisites

- [Node.js](https://nodejs.org/) (for the Squad CLI)
- [Git](https://git-scm.com/)
- [GitHub Copilot](https://github.com/features/copilot) with custom skills support

### Install the Skill

Clone or download this repository into your Copilot skills directory:

```bash
# Clone the repo
git clone https://github.com/spboyer/vapor-squad.git

# Or download and extract to your preferred location
```

Register the skill in your Copilot configuration by pointing to the `vapor-squad/` directory containing `SKILL.md`.

### Trigger Phrases

Once installed, the skill activates when you say things like:

- *"hidden squad"*
- *"vapor squad"*
- *"local squad"*
- *"squad without committing"*
- *"use squad but don't track it"*
- *"invisible squad"*

## Usage

Open Copilot in any Git repository and use one of the trigger phrases. The skill will automatically:

1. Detect your OS and run the appropriate setup script
2. Install the Squad CLI if it's not already installed
3. Configure local git exclusions and run `squad init`
4. Clean up any side effects so `git status` stays clean

**macOS / Linux:**

```bash
bash scripts/setup_vapor_squad.sh [repo-path]
```

**Windows (PowerShell):**

```powershell
powershell -ExecutionPolicy Bypass -File scripts/setup_vapor_squad.ps1 [-RepoPath <repo-path>]
```

After setup, open Copilot and say **"set up the team"** to start using Squad.

## How It Works

Vapor Squad leverages Git's built-in **per-repo local excludes** file (`.git/info/exclude`). This file works identically to `.gitignore` but lives inside the `.git/` directory — which is never tracked or committed. That means zero changes to the repository itself.

The setup script performs these steps:

1. **Verifies** the target directory is a git repository
2. **Installs** the Squad CLI globally via npm if not already present
3. **Adds exclusion patterns** to `.git/info/exclude` for all Squad-generated files (`.squad/`, `.squad-templates/`, `squad.config.ts`, workflow files, etc.)
4. **Runs `squad init`** to bootstrap Squad in the repo
5. **Reverts** any modifications Squad made to already-tracked files (e.g., `.gitignore`, `.gitattributes`)
6. **Detects** any new untracked files Squad created and adds them to the exclude list
7. **Verifies** that `git status` is clean — Squad is fully active but invisible

### Why `.git/info/exclude`?

| Approach | Trade-off |
|----------|-----------|
| **`.git/info/exclude`** ✅ | Zero repo changes, per-clone, permanent — but local only |
| `.gitignore` | Visible to the team — but requires a commit |
| Global `~/.gitignore_global` | Works everywhere — but suppresses `.squad/` in repos that *want* it |

### Important Notes

- **Per-clone:** `.git/info/exclude` is local to each clone. Re-run the script on new clones.
- **Idempotent:** Safe to run multiple times — it won't duplicate patterns.
- **Non-destructive:** Never modifies committed files; all changes stay inside `.git/`.
- **Upgrades:** After running `squad upgrade`, re-run the setup script to catch any new files.

## License

MIT
