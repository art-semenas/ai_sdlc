# Generates/updates fusion.code-workspace based on .gitmodules
# Adds agent/ and scripts/ plus all submodule folders
# Tasks from .vscode/tasks.json are embedded so they appear in the workspace

$ErrorActionPreference = 'Stop'

# Always operate from repo root regardless of where the script is invoked from
$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

$outFile = "fusion.code-workspace"

# Read submodule paths from .gitmodules (values, not keys)
$modulePaths = @()
if (Test-Path ".gitmodules") {
  $raw = git config --file .gitmodules --get-regexp 'submodule\..*\.path' 2>$null
  if ($LASTEXITCODE -eq 0 -and $raw) {
    $modulePaths = @($raw) | ForEach-Object { ($_ -split '\s+', 2)[1].Trim() } | Sort-Object
  }
}

$folders = @(
  @{ path = "."; name = "fusion-workspace" },
  @{ path = "agent" },
  @{ path = "scripts" }
)

foreach ($p in $modulePaths) {
  $folders += @{ path = $p }
}

$settings = [ordered]@{
  "files.eol"                                  = "\n"
  "files.trimTrailingWhitespace"               = $true
  "editor.formatOnSave"                        = $true
  "git.autofetch"                              = $true
  "terminal.integrated.defaultProfile.windows" = "PowerShell"
}

# Embed tasks from .vscode/tasks.json so they're visible as workspace tasks
$tasksSection = $null
$vscodeTasks = Join-Path $repoRoot ".vscode\tasks.json"
if (Test-Path $vscodeTasks) {
  $tasksSection = Get-Content $vscodeTasks -Raw | ConvertFrom-Json
}

$workspaceObj = [ordered]@{
  folders  = $folders
  settings = $settings
}

if ($null -ne $tasksSection) {
  $workspaceObj['tasks'] = $tasksSection
}

$json = $workspaceObj | ConvertTo-Json -Depth 10
Set-Content -Path $outFile -Value $json -Encoding UTF8

Write-Host "[workspace] generated: $outFile"
Write-Host "[workspace] folders:   $($folders.Count)"
if ($modulePaths.Count -gt 0) {
  $modulePaths | ForEach-Object { Write-Host "             submodule: $_" }
}