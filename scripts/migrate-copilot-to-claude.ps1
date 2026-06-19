<#
.SYNOPSIS
    Migrates .github/copilot-instructions.md and .github/instructions/*.instructions.md
    to the Claude Code convention (CLAUDE.md + .claude/rules/) for all non-Jahia repos.

.PARAMETER DryRun
    Print actions without writing or deleting any files.
#>
param(
    [switch]$DryRun
)

$workspaceRoot = Split-Path -Parent $PSScriptRoot
$reposPath = Join-Path $workspaceRoot "repos"

$excludedRepos = @(
    "fusion-jahia-*",
    "fusion-customer-dashboard-frontend"
)

function Should-Exclude($repoName) {
    foreach ($pattern in $excludedRepos) {
        if ($repoName -like $pattern) { return $true }
    }
    return $false
}

function Convert-Frontmatter($content) {
    # Replace: applyTo: '...' or applyTo: "..." with globs: "**"
    # The file moves into the repo's .claude/rules/, so scope is the whole repo
    $converted = $content -replace '(?m)^applyTo:.*$', 'globs: "**"'
    return $converted
}

function Strip-CopilotHeading($content) {
    # Remove the "# Copilot Instructions" heading line and any blank line after it
    $lines = $content -split "`n"
    $result = @()
    $skipNext = $false
    foreach ($line in $lines) {
        if ($line.TrimEnd() -eq "# Copilot Instructions") {
            $skipNext = $true
            continue
        }
        if ($skipNext -and $line.Trim() -eq "") {
            $skipNext = $false
            continue
        }
        $skipNext = $false
        $result += $line
    }
    # Trim leading blank lines
    while ($result.Count -gt 0 -and $result[0].Trim() -eq "") {
        $result = $result[1..($result.Count - 1)]
    }
    return ($result -join "`n").TrimEnd()
}

$repos = Get-ChildItem -Path $reposPath -Directory | Where-Object { -not (Should-Exclude $_.Name) }

$migratedCount = 0
$skippedCount = 0

foreach ($repo in $repos) {
    $stubPath = Join-Path $repo.FullName ".github\copilot-instructions.md"
    $sidecarsDir = Join-Path $repo.FullName ".github\instructions"
    $claudeMdPath = Join-Path $repo.FullName "CLAUDE.md"
    $claudeRulesDir = Join-Path $repo.FullName ".claude\rules"

    $hasStub = Test-Path $stubPath
    $hasSidecars = (Test-Path $sidecarsDir) -and ((Get-ChildItem -Path $sidecarsDir -Filter "*.instructions.md" -ErrorAction SilentlyContinue).Count -gt 0)

    if (-not $hasStub -and -not $hasSidecars) {
        $skippedCount++
        continue
    }

    Write-Host "`n[$($repo.Name)]" -ForegroundColor Cyan

    # 1. Create CLAUDE.md from stub
    if ($hasStub) {
        $stubContent = Get-Content $stubPath -Raw -Encoding UTF8
        $claudeContent = Strip-CopilotHeading $stubContent

        if ($DryRun) {
            Write-Host "  [DRY] Would write CLAUDE.md ($($claudeContent.Length) chars)" -ForegroundColor Yellow
        } else {
            Set-Content -Path $claudeMdPath -Value $claudeContent -Encoding UTF8 -NoNewline
            Write-Host "  Created CLAUDE.md" -ForegroundColor Green
        }
    }

    # 2. Move sidecars to .claude/rules/
    if ($hasSidecars) {
        $sidecars = Get-ChildItem -Path $sidecarsDir -Filter "*.instructions.md"
        foreach ($sidecar in $sidecars) {
            $destPath = Join-Path $claudeRulesDir $sidecar.Name
            $sidecarContent = Get-Content $sidecar.FullName -Raw -Encoding UTF8
            $convertedContent = Convert-Frontmatter $sidecarContent

            if ($DryRun) {
                Write-Host "  [DRY] Would move $($sidecar.Name) -> .claude/rules/$($sidecar.Name)" -ForegroundColor Yellow
            } else {
                if (-not (Test-Path $claudeRulesDir)) {
                    New-Item -ItemType Directory -Path $claudeRulesDir -Force | Out-Null
                }
                Set-Content -Path $destPath -Value $convertedContent -Encoding UTF8 -NoNewline
                Remove-Item $sidecar.FullName -Force
                Write-Host "  Moved $($sidecar.Name) -> .claude/rules/" -ForegroundColor Green
            }
        }

        # Remove empty .github/instructions/ directory
        if (-not $DryRun) {
            $remaining = Get-ChildItem -Path $sidecarsDir -ErrorAction SilentlyContinue
            if ($null -eq $remaining -or $remaining.Count -eq 0) {
                Remove-Item $sidecarsDir -Force
                Write-Host "  Removed empty .github/instructions/" -ForegroundColor DarkGray
            }
        } elseif ($DryRun) {
            Write-Host "  [DRY] Would remove .github/instructions/ (if empty after move)" -ForegroundColor Yellow
        }
    }

    # 3. Delete old stub
    if ($hasStub) {
        if ($DryRun) {
            Write-Host "  [DRY] Would delete .github/copilot-instructions.md" -ForegroundColor Yellow
        } else {
            Remove-Item $stubPath -Force
            Write-Host "  Deleted .github/copilot-instructions.md" -ForegroundColor DarkGray
        }
    }

    $migratedCount++
}

Write-Host "`n----------------------------------------" -ForegroundColor White
Write-Host "Repos migrated : $migratedCount" -ForegroundColor Green
Write-Host "Repos skipped  : $skippedCount (no copilot-instructions.md or sidecars)" -ForegroundColor DarkGray
if ($DryRun) {
    Write-Host "`n[DRY RUN — no files were changed]" -ForegroundColor Yellow
}
