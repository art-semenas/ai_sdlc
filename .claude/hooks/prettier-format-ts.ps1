#!/usr/bin/env pwsh
# PostToolUse formatter for fusion-workspace.
#
# Runs prettier on any .ts or .md file after a Write/Edit/MultiEdit tool call.
# Prettier is discovered via npx and picks up the nearest .prettierrc config
# by walking up from the file's directory — correct for each submodule.
# .prettierignore at the workspace root excludes .claude/**, repos/**, and
# agent/runs/** so skill files and instruction markdown are never reformatted.
#
# Exits 0 always (fail-open): formatting is best-effort and must never block.

try {
    $raw = [Console]::In.ReadToEnd()
    if ([string]::IsNullOrWhiteSpace($raw)) { exit 0 }
    $payload = $raw | ConvertFrom-Json
    $path = $payload.tool_input.file_path
    if ([string]::IsNullOrWhiteSpace($path)) { exit 0 }
    if ($path -notmatch '\.(ts|md)$') { exit 0 }
    if (-not (Test-Path $path)) { exit 0 }
}
catch {
    exit 0
}

try {
    npx --yes prettier --write $path 2>$null
}
catch {
    # Fail open: a missing or broken prettier must never block real work.
}

exit 0
