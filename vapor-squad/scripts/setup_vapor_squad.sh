#!/usr/bin/env bash
# vapor-squad: Set up Squad in a repo without committing any Squad files.
# Usage: bash setup_vapor_squad.sh [repo-path]
#
# This script:
#   1. Verifies the target is a git repo
#   2. Checks if squad CLI is installed
#   3. Adds Squad patterns to .git/info/exclude
#   4. Runs squad init
#   5. Reverts any changes Squad made to tracked files
#   6. Adds any new Squad-generated files to .git/info/exclude
#   7. Verifies git status is clean

set -euo pipefail

REPO="${1:-.}"
cd "$REPO"

# --- Verify git repo ---
if ! git rev-parse --show-toplevel >/dev/null 2>&1; then
  echo "❌ Not a git repository: $(pwd)"
  exit 1
fi

REPO_ROOT=$(git rev-parse --show-toplevel)
cd "$REPO_ROOT"
echo "📂 Repo: $REPO_ROOT"

# --- Check squad CLI ---
if ! command -v squad >/dev/null 2>&1; then
  echo "📦 Installing Squad CLI..."
  npm install -g @bradygaster/squad-cli
fi
echo "✅ Squad CLI: $(which squad)"

# --- Snapshot tracked files before init ---
TRACKED_BEFORE=$(git diff --name-only 2>/dev/null || true)

# --- Add core exclusions to .git/info/exclude ---
EXCLUDE="$REPO_ROOT/.git/info/exclude"
mkdir -p "$(dirname "$EXCLUDE")"

# Only add patterns not already present
add_exclude() {
  local pattern="$1"
  if ! grep -qxF "$pattern" "$EXCLUDE" 2>/dev/null; then
    echo "$pattern" >> "$EXCLUDE"
  fi
}

echo "" >> "$EXCLUDE"
echo "# Vapor Squad — local-only Squad (not committed)" >> "$EXCLUDE"
add_exclude ".squad/"
add_exclude ".squad-templates/"
add_exclude ".squad-workstream"
add_exclude "squad.config.ts"
add_exclude "squad-export.json"

echo "✅ Core exclusions added to .git/info/exclude"

# --- Run squad init ---
echo "🚀 Running squad init..."
squad init

# --- Revert any changes to tracked files ---
TRACKED_AFTER=$(git diff --name-only 2>/dev/null || true)
if [ -n "$TRACKED_AFTER" ]; then
  echo "🔄 Reverting Squad's changes to tracked files..."
  git diff --name-only | while IFS= read -r file; do
    git checkout "$file" 2>/dev/null && echo "   restored: $file"
  done
fi

# --- Detect and exclude Squad-generated untracked files ---
UNTRACKED=$(git status --porcelain 2>/dev/null | grep '^??' | awk '{print $2}')
if [ -n "$UNTRACKED" ]; then
  echo "🔒 Adding Squad-generated files to .git/info/exclude..."
  echo "$UNTRACKED" | while IFS= read -r file; do
    case "$file" in
      .github/agents/squad.agent.md|.github/agents/)
        add_exclude "$file" && echo "   excluded: $file" ;;
      .github/workflows/squad-*|.github/workflows/sync-squad-labels.yml)
        add_exclude "$file" && echo "   excluded: $file" ;;
      .copilot/|.copilot/*)
        add_exclude "$file" && echo "   excluded: $file" ;;
      .github/)
        # Squad created the entire .github/ dir — exclude Squad-specific contents
        for sub in agents/squad.agent.md workflows/squad-heartbeat.yml workflows/squad-issue-assign.yml workflows/squad-triage.yml workflows/sync-squad-labels.yml; do
          if [ -e ".github/$sub" ]; then
            add_exclude ".github/$sub"
            echo "   excluded: .github/$sub"
          fi
        done
        ;;
    esac
  done
fi

# --- Handle .gitattributes and .gitignore Squad may have created/modified ---
# If these are new (untracked) and contain only Squad content, exclude them
for f in .gitattributes .gitignore; do
  if git status --porcelain "$f" 2>/dev/null | grep -q '^??'; then
    # File is new and untracked — Squad created it. Exclude and delete.
    add_exclude "$f"
    rm -f "$f"
    echo "   excluded + removed Squad-created: $f"
  fi
done

# --- Final verification ---
STATUS=$(git status --porcelain 2>/dev/null)
if [ -z "$STATUS" ]; then
  echo ""
  echo "✅ Vapor Squad active. Git status is clean."
  echo "   Squad state lives in .squad/ but is invisible to git."
  echo ""
  echo "Next: open Copilot and say 'set up the team'"
else
  echo ""
  echo "⚠️  Some files still visible to git:"
  echo "$STATUS"
  echo "   Add them to .git/info/exclude manually."
fi
