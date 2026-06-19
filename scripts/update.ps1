# Updates all submodules to the latest commit on their tracked branch
$ErrorActionPreference = 'Stop'

Write-Host "[update] syncing submodule urls..."
git submodule sync --recursive | Out-Host

Write-Host "[update] updating submodules (parallel)..."
git submodule update --remote --rebase --recursive --jobs 8 --progress | Out-Host

Write-Host "[update] done"