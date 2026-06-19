# Initializes all submodules
$ErrorActionPreference = 'Stop'

Write-Host "[init] syncing submodule config..."
git submodule sync --recursive | Out-Host

Write-Host "[init] init + update submodules..."
git submodule update --init --recursive | Out-Host

Write-Host "[init] done"