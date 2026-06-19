param(
    [Parameter(Mandatory)][string]$RunFolder
)

$errors = @()

foreach ($f in 'story.md', 'plan.md', 'status.yaml') {
    $p = Join-Path $RunFolder $f
    if (-not (Test-Path -Path $p)) {
        $errors += "missing-file:$f"
        continue
    }
    if ((Get-Item $p).Length -eq 0) {
        $errors += "empty-file:$f"
    }
}

# Common-to-both-tracks heading checks. Anchored to line start so they never
# match `##` text that appears inside `## Raw Story` content. Track-specific
# section checks are handled by Section 5a self-review, not by this command.
$expected = @{
    'story.md'    = @('^# ', '^## Raw Story')
    'plan.md'     = @('^# ', '^## Summary', '^## Scope and Change Surfaces',
                      '^## Candidate Repos', '^## Acceptance Criteria and Checklist',
                      '^## Validation')
    'status.yaml' = @('^acceptanceCriteria:', '^tasks:', '^gates:')
}

foreach ($file in $expected.Keys) {
    $p = Join-Path $RunFolder $file
    if (-not (Test-Path -Path $p)) { continue }
    foreach ($pattern in $expected[$file]) {
        if (-not (Select-String -Path $p -Pattern $pattern -Quiet)) {
            $errors += "${file}-missing:$pattern"
        }
    }
}

if ($errors.Count -eq 0) {
    'diagnostics: clean'
    exit 0
} else {
    foreach ($e in $errors) { "diagnostics: $e" }
    exit 1
}
