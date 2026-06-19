<#
.SYNOPSIS
    Creates feature branch, commits migration changes, pushes, and opens a PR
    for every repo that has migration-related uncommitted changes.
.PARAMETER DryRun
    Print actions without executing git or gh commands.
#>
param([switch]$DryRun)

$workspaceRoot = Split-Path -Parent $PSScriptRoot
$reposPath = Join-Path $workspaceRoot "repos"
$branchName = "FUBP-0000-migrate-copilot-to-claude"
$commitMsg = "refactor(claude): migrate copilot instructions to Claude Code convention"
$prTitle = "refactor(claude): migrate copilot instructions to Claude Code convention"

$prBody = @'
## Summary

- Replaces `.github/copilot-instructions.md` with `CLAUDE.md` at repo root — auto-loaded by Claude Code when working in this repo
- Moves `.github/instructions/*.instructions.md` sidecars to `.claude/rules/` with frontmatter updated from `applyTo:` → `globs: "**"`
- Removes empty `.github/instructions/` directories

## Why

Aligns this repo with the Claude Code native instruction convention so per-repo context is loaded automatically, without requiring a manual stub-reading step.

## Test plan

- [ ] `CLAUDE.md` exists at repo root with repo-specific context
- [ ] `.claude/rules/*.instructions.md` exists with `globs: "**"` frontmatter
- [ ] `.github/copilot-instructions.md` is deleted
- [ ] Open a file in this repo in Claude Code and confirm repo context loads automatically

🤖 Generated with [Claude Code](https://claude.com/claude-code)
'@

$excludedPatterns = @("fusion-jahia-*", "fusion-customer-dashboard-frontend")

function Should-Exclude($name) {
    foreach ($p in $excludedPatterns) { if ($name -like $p) { return $true } }
    return $false
}

function Process-Repo($repoPath, $repoName) {
    Write-Host "`n[$repoName]" -ForegroundColor Cyan

    $status = git -C $repoPath status --porcelain 2>$null
    if (-not $status) {
        Write-Host "  No changes — skipping" -ForegroundColor DarkGray
        return
    }

    if ($DryRun) {
        Write-Host "  [DRY] checkout -b $branchName" -ForegroundColor Yellow
        Write-Host "  [DRY] stage + commit: $commitMsg" -ForegroundColor Yellow
        Write-Host "  [DRY] push + gh pr create" -ForegroundColor Yellow
        return
    }

    # Create branch
    $out = git -C $repoPath checkout -b $branchName 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  WARN: branch creation failed (may already exist): $out" -ForegroundColor Yellow
        git -C $repoPath checkout $branchName 2>$null
    } else {
        Write-Host "  Branch: $branchName" -ForegroundColor Green
    }

    # Stage new files
    if (Test-Path (Join-Path $repoPath "CLAUDE.md")) {
        git -C $repoPath add CLAUDE.md | Out-Null
    }
    if (Test-Path (Join-Path $repoPath ".claude")) {
        git -C $repoPath add .claude/ | Out-Null
    }
    # Stage deletions in .github/ (copilot-instructions.md + instructions/ dir)
    $githubDir = Join-Path $repoPath ".github"
    if (Test-Path $githubDir) {
        git -C $repoPath add -u .github/ | Out-Null
    } else {
        # .github/ itself was fully removed — tell git to stage that deletion
        git -C $repoPath add -u -- .github 2>$null | Out-Null
    }
    # fusion-core-api-definition-tmp: stage deletions in sources/
    if ($repoName -eq "fusion-core-api-definition-tmp") {
        git -C $repoPath add -u sources/ | Out-Null
    }

    # Commit
    $result = git -C $repoPath commit -m $commitMsg 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  ERROR committing: $result" -ForegroundColor Red
        return
    }
    Write-Host "  Committed" -ForegroundColor Green

    # Push
    $pushOut = git -C $repoPath push -u origin $branchName 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  ERROR pushing: $pushOut" -ForegroundColor Red
        return
    }
    Write-Host "  Pushed" -ForegroundColor Green

    # Create PR
    Push-Location $repoPath
    try {
        $prOut = gh pr create --title $prTitle --base main --head $branchName --body $prBody 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Host "  PR: $prOut" -ForegroundColor Green
        } else {
            Write-Host "  ERROR creating PR: $prOut" -ForegroundColor Red
        }
    } finally {
        Pop-Location
    }
}

# --- Process all dirty submodule repos ---
$repos = Get-ChildItem -Path $reposPath -Directory | Where-Object { -not (Should-Exclude $_.Name) }
foreach ($repo in $repos) {
    Process-Repo $repo.FullName $repo.Name
}

# --- Process workspace root ---
Write-Host "`n[fusion-workspace (root)]" -ForegroundColor Cyan
$wsStatus = git -C $workspaceRoot status --porcelain 2>$null | Where-Object { $_ -notmatch '^\s*M repos/' }
if ($wsStatus) {
    if ($DryRun) {
        Write-Host "  [DRY] checkout -b $branchName" -ForegroundColor Yellow
        Write-Host "  [DRY] stage workspace files + commit" -ForegroundColor Yellow
        Write-Host "  [DRY] push + gh pr create" -ForegroundColor Yellow
    } else {
        git -C $workspaceRoot checkout -b $branchName 2>$null
        git -C $workspaceRoot add CLAUDE.md .claude/rules/repo-instructions-authoring.instructions.md scripts/migrate-copilot-to-claude.ps1 scripts/create-migration-prs.ps1
        git -C $workspaceRoot commit -m $commitMsg
        git -C $workspaceRoot push -u origin $branchName
        Push-Location $workspaceRoot
        try {
            $prOut = gh pr create --title $prTitle --base main --head $branchName --body $prBody 2>&1
            Write-Host "  Workspace PR: $prOut" -ForegroundColor Green
        } finally { Pop-Location }
    }
} else {
    Write-Host "  No workspace-level file changes (submodule pointers excluded)" -ForegroundColor DarkGray
}

Write-Host "`nDone." -ForegroundColor White
