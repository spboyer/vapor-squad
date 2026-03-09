# How It Works

Vapor Squad uses Git's built-in **per-repo local excludes** (`.git/info/exclude`) to keep
Squad files invisible to version control. This file works identically to `.gitignore` but
lives inside `.git/` — which is never tracked or committed.

## Why .git/info/exclude?

| Approach | Pros | Cons |
|----------|------|------|
| `.git/info/exclude` ✅ | Zero repo changes, per-repo, permanent | Only applies to your local clone |
| Global `~/.gitignore_global` | Works across all repos | Suppresses `.squad/` everywhere — even repos that want it |
| `squad init --global` | Keeps state in `~/.squad/` | Loses project-specific context |
| Adding to `.gitignore` | Visible to team | Requires a PR/commit, may not be welcome on shared repos |

## What Gets Excluded

The setup script adds these patterns:

```
.squad/                              # All Squad state (team, agents, decisions, logs)
.squad-templates/                    # Squad template overrides
.squad-workstream                    # SubSquad activation file
squad.config.ts                      # SDK-first config (if used)
squad-export.json                    # Portable squad export
.github/agents/squad.agent.md       # Squad coordinator agent prompt
.github/workflows/squad-*.yml       # Squad GitHub workflows
.github/workflows/sync-squad-labels.yml
.copilot/                            # Copilot MCP config (if created by Squad)
```

It also reverts any modifications Squad makes to already-tracked files (`.gitignore`,
`.gitattributes`) during `squad init`.

## Manual Setup (Without the Script)

If you prefer to set up manually:

```bash
# 1. Add exclusions
cat >> .git/info/exclude << 'EOF'

# Vapor Squad
.squad/
.squad-templates/
.squad-workstream
squad.config.ts
squad-export.json
EOF

# 2. Run squad init
squad init

# 3. Revert tracked file changes
git checkout .gitignore .gitattributes 2>/dev/null

# 4. Exclude any new untracked files
git status --porcelain | grep '^??' | awk '{print $2}' >> .git/info/exclude

# 5. Verify clean
git status
```

## Upgrading Squad

When upgrading Squad (`squad upgrade`), re-run the setup script or manually check for new
files that Squad may have added. The script is idempotent — safe to run multiple times.

## Multiple Clones

`.git/info/exclude` is per-clone. If you clone the repo again, re-run the setup script
in the new clone to re-establish the vapor squad.
