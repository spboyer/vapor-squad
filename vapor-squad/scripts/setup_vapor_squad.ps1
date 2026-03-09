#Requires -Version 5.1
<#
.SYNOPSIS
    vapor-squad: Set up Squad in a repo without committing any Squad files.
.DESCRIPTION
    This script:
      1. Verifies the target is a git repo
      2. Checks if squad CLI is installed
      3. Adds Squad patterns to .git/info/exclude
      4. Runs squad init
      5. Reverts any changes Squad made to tracked files
      6. Adds any new Squad-generated files to .git/info/exclude
      7. Verifies git status is clean
.PARAMETER RepoPath
    Path to the repository. Defaults to the current directory.
#>
param(
    [string]$RepoPath = "."
)

$ErrorActionPreference = "Stop"

Set-Location $RepoPath

# --- Verify git repo ---
$gitCheck = git rev-parse --show-toplevel 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Not a git repository: $(Get-Location)" -ForegroundColor Red
    exit 1
}

$RepoRoot = ($gitCheck | Out-String).Trim()
Set-Location $RepoRoot
Write-Host "📂 Repo: $RepoRoot"

# --- Check squad CLI ---
$squadCmd = Get-Command squad -ErrorAction SilentlyContinue
if (-not $squadCmd) {
    Write-Host "📦 Installing Squad CLI..."
    npm install -g @bradygaster/squad-cli
}
$squadPath = (Get-Command squad -ErrorAction SilentlyContinue).Source
Write-Host "✅ Squad CLI: $squadPath"

# --- Snapshot tracked files before init ---
$TrackedBefore = git diff --name-only 2>$null

# --- Add core exclusions to .git/info/exclude ---
$ExcludePath = Join-Path $RepoRoot ".git" "info" "exclude"
$ExcludeDir = Split-Path $ExcludePath -Parent
if (-not (Test-Path $ExcludeDir)) {
    New-Item -ItemType Directory -Path $ExcludeDir -Force | Out-Null
}
if (-not (Test-Path $ExcludePath)) {
    New-Item -ItemType File -Path $ExcludePath -Force | Out-Null
}

function Add-Exclude {
    param([string]$Pattern)
    $content = Get-Content $ExcludePath -ErrorAction SilentlyContinue
    if ($content -notcontains $Pattern) {
        Add-Content -Path $ExcludePath -Value $Pattern
    }
}

Add-Content -Path $ExcludePath -Value ""
Add-Content -Path $ExcludePath -Value "# Vapor Squad — local-only Squad (not committed)"
Add-Exclude ".squad/"
Add-Exclude ".squad-templates/"
Add-Exclude ".squad-workstream"
Add-Exclude "squad.config.ts"
Add-Exclude "squad-export.json"

Write-Host "✅ Core exclusions added to .git/info/exclude"

# --- Run squad init ---
Write-Host "🚀 Running squad init..."
squad init

# --- Revert any changes to tracked files ---
$TrackedAfter = git diff --name-only 2>$null
if ($TrackedAfter) {
    Write-Host "🔄 Reverting Squad's changes to tracked files..."
    $TrackedAfter | ForEach-Object {
        git checkout $_ 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "   restored: $_"
        }
    }
}

# --- Detect and exclude Squad-generated untracked files ---
$Untracked = git status --porcelain 2>$null | Where-Object { $_ -match '^\?\?' } | ForEach-Object { ($_ -replace '^\?\?\s+', '').Trim() }
if ($Untracked) {
    Write-Host "🔒 Adding Squad-generated files to .git/info/exclude..."
    foreach ($file in $Untracked) {
        switch -Wildcard ($file) {
            ".github/agents/squad.agent.md" {
                Add-Exclude $file; Write-Host "   excluded: $file"
            }
            ".github/agents/" {
                Add-Exclude $file; Write-Host "   excluded: $file"
            }
            ".github/workflows/squad-*" {
                Add-Exclude $file; Write-Host "   excluded: $file"
            }
            ".github/workflows/sync-squad-labels.yml" {
                Add-Exclude $file; Write-Host "   excluded: $file"
            }
            ".copilot/*" {
                Add-Exclude $file; Write-Host "   excluded: $file"
            }
            ".copilot/" {
                Add-Exclude $file; Write-Host "   excluded: $file"
            }
            ".github/" {
                $subFiles = @(
                    "agents/squad.agent.md",
                    "workflows/squad-heartbeat.yml",
                    "workflows/squad-issue-assign.yml",
                    "workflows/squad-triage.yml",
                    "workflows/sync-squad-labels.yml"
                )
                foreach ($sub in $subFiles) {
                    $subPath = Join-Path ".github" $sub
                    if (Test-Path $subPath) {
                        Add-Exclude ".github/$sub"
                        Write-Host "   excluded: .github/$sub"
                    }
                }
            }
        }
    }
}

# --- Handle .gitattributes and .gitignore Squad may have created/modified ---
foreach ($f in @(".gitattributes", ".gitignore")) {
    $porcelain = git status --porcelain $f 2>$null
    if ($porcelain -match '^\?\?') {
        Add-Exclude $f
        Remove-Item -Path $f -Force -ErrorAction SilentlyContinue
        Write-Host "   excluded + removed Squad-created: $f"
    }
}

# --- Final verification ---
$Status = git status --porcelain 2>$null
if (-not $Status) {
    Write-Host ""
    Write-Host "✅ Vapor Squad active. Git status is clean." -ForegroundColor Green
    Write-Host "   Squad state lives in .squad/ but is invisible to git."
    Write-Host ""
    Write-Host "Next: open Copilot and say 'set up the team'"
} else {
    Write-Host ""
    Write-Host "⚠️  Some files still visible to git:" -ForegroundColor Yellow
    Write-Host $Status
    Write-Host "   Add them to .git/info/exclude manually."
}
