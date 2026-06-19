param(
    [int]$MaxLines = 250,
    [switch]$FailOnFindings,
    [switch]$FailOnHardFindings,
    [switch]$AsJson
)

$workspaceRoot = Split-Path $PSScriptRoot -Parent
$reposRoot = Join-Path $workspaceRoot 'repos'

$boilerplateChecks = @(
    @{ Name = 'build-test-block'; Pattern = 'Build, Test, and Validation|Build\s*&\s*Test|Always follow this sequence' }
    @{ Name = 'rhombus-pattern'; Pattern = 'Rhombus Pattern|Rhombus Testing' }
    @{ Name = 'core-engineering-principles'; Pattern = 'Core Engineering Principles' }
    @{ Name = 'strict-typescript'; Pattern = 'Use strict TypeScript|strict TypeScript' }
    @{ Name = 'npm-ci-boilerplate'; Pattern = 'npm ci' }
)

$files = Get-ChildItem -Path $reposRoot -Recurse -Filter 'copilot-instructions.md' |
Where-Object {
    $_.FullName -like '*\.github\copilot-instructions.md' -and
    $_.FullName -notlike '*\node_modules\*'
} |
Sort-Object FullName

$results = foreach ($file in $files) {
    $content = Get-Content -Path $file.FullName -Raw
    $lines = ($content -split "`r?`n").Count

    $matchedChecks = @(
        foreach ($check in $boilerplateChecks) {
            if ($content -match $check.Pattern) {
                $check.Name
            }
        }
    )

    $relativePath = $file.FullName.Substring($workspaceRoot.Length + 1).Replace('\', '/')
    $hardFindings = @()
    $advisoryFindings = @()

    if ($lines -gt $MaxLines) {
        $hardFindings += "oversized:${lines}"
    }

    if ($content -notmatch 'AGENTS\.md') {
        $hardFindings += 'missing-workspace-reference'
    }

    if ($content -notmatch 'repo-copilot-instructions-standard\.md') {
        $hardFindings += 'missing-standard-reference'
    }

    foreach ($matchedCheck in $matchedChecks) {
        $advisoryFindings += "boilerplate:$matchedCheck"
    }

    [pscustomobject]@{
        Path              = $relativePath
        Lines             = $lines
        BoilerplateHits   = $matchedChecks.Count
        BoilerplateChecks = if ($matchedChecks.Count -gt 0) { $matchedChecks -join ', ' } else { '' }
        HardFindings      = if ($hardFindings.Count -gt 0) { $hardFindings -join ', ' } else { '' }
        AdvisoryFindings  = if ($advisoryFindings.Count -gt 0) { $advisoryFindings -join ', ' } else { '' }
        Findings          = @($hardFindings + $advisoryFindings) -join ', '
        HasHardFailures   = $hardFindings.Count -gt 0
        HasAdvisories     = $advisoryFindings.Count -gt 0
        Pass              = ($hardFindings.Count -eq 0) -and ($advisoryFindings.Count -eq 0)
    }
}

if ($AsJson) {
    $results | ConvertTo-Json -Depth 3
}
else {
    $hardResults = $results | Where-Object { $_.HasHardFailures } | Sort-Object Lines -Descending
    $advisoryOnlyResults = $results | Where-Object { (-not $_.HasHardFailures) -and $_.HasAdvisories } | Sort-Object Lines -Descending

    Write-Host 'Hard failures:'

    if ($hardResults.Count -eq 0) {
        Write-Host '- None'
    }
    else {
        foreach ($result in $hardResults) {
            Write-Host ("- {0} | lines={1} | hard={2} | advisory={3}" -f $result.Path, $result.Lines, $result.HardFindings, $result.AdvisoryFindings)
        }
    }

    Write-Host ''
    Write-Host 'Advisories only:'

    if ($advisoryOnlyResults.Count -eq 0) {
        Write-Host '- None'
    }
    else {
        foreach ($result in $advisoryOnlyResults) {
            Write-Host ("- {0} | lines={1} | advisory={2}" -f $result.Path, $result.Lines, $result.AdvisoryFindings)
        }
    }

    Write-Host ''
    Write-Host ("Summary: checked={0}, hardFailures={1}, advisoriesOnly={2}, maxLines={3}" -f $results.Count, $hardResults.Count, $advisoryOnlyResults.Count, $MaxLines)

    Write-Host ''
    Write-Host 'Checklist:'
    Write-Host '- Repo-level files should reference AGENTS.md.'
    Write-Host '- Repo-level files should reference repo-copilot-instructions-standard.md.'
    Write-Host "- Most repo-level files should stay at or below $MaxLines lines."
    Write-Host '- Repeated build/test sections and generic testing philosophy belong in shared docs, not repo deltas.'
}

if ($FailOnFindings -and ($results | Where-Object { -not $_.Pass })) {
    exit 1
}

if ($FailOnHardFindings -and ($results | Where-Object { $_.HasHardFailures })) {
    exit 1
}