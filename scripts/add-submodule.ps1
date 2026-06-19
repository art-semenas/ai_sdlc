# Adds a git submodule under repos/<Name> and regenerates the workspace file.
# The GitHub org is derived automatically from this repo's origin remote.
param(
  [Parameter(Mandatory)][string]$Name
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

# Derive org from origin, e.g. https://github.com/centralnicgroup/fusion-workspace
$originUrl = git remote get-url origin 2>$null
if (-not $originUrl) {
  Write-Error "No 'origin' remote found."
  exit 1
}
# Handles both https://github.com/ORG/REPO and git@github.com:ORG/REPO patterns
if ($originUrl -match 'github\.com[/:]([^/]+)/') {
  $org = $Matches[1]
}
else {
  Write-Error "Cannot parse org from origin URL: $originUrl"
  exit 1
}

$path = "repos/$Name"

Write-Host "[submodule] org:  $org"
Write-Host "[submodule] repo: $org/$Name"
Write-Host "[submodule] path: $path"

# Use gh to resolve the HTTPS URL (no SSH key required; relies on gh auth)
$httpsUrl = gh repo view "$org/$Name" --json url --jq ".url" 2>&1
if ($LASTEXITCODE -ne 0) {
  Write-Error "gh could not find repo '$org/$Name': $httpsUrl"
  exit 1
}

Write-Host "[submodule] url:  $httpsUrl"

git submodule add $httpsUrl $path
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[submodule] regenerating workspace..."
& "$PSScriptRoot/gen-workspace.ps1"
