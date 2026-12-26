param([switch]$BuildOnly, [switch]$SkipUpdate)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
# Only fast-forward a clean main checkout; never discard user edits.
if (-not $SkipUpdate -and (Test-Path (Join-Path $Root '.git')) -and (Get-Command git.exe -ErrorAction SilentlyContinue)) {
    $Branch = & git.exe -C $Root branch --show-current
    $Dirty = & git.exe -C $Root status --porcelain
    if ($Branch -eq 'main' -and -not $Dirty) {
        & git.exe -C $Root pull --ff-only origin main
        if ($LASTEXITCODE -ne 0) { throw 'Cannot fast-forward main. Update in GitHub Desktop and retry; no work was overwritten.' }
    } else { Write-Host "Using local $Branch checkout (not auto-updating a modified or non-main branch)." }
} else { Write-Host 'Using the supplied source checkout.' }
& (Join-Path $PSScriptRoot 'Setup.ps1')
$Out = Join-Path $Root 'build\MovementLab.rbxlx'
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Out) | Out-Null
& (Join-Path $Root '.tools\rojo.exe') build (Join-Path $Root 'default.project.json') -o $Out
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $Out)) { throw 'Roblox place build failed.' }
Write-Host "Built: $Out"
if ($BuildOnly) { exit 0 }
try { Start-Process -FilePath $Out } catch {
    Write-Host "Open the file above from Roblox Studio (File > Open from File), then press Play."
    throw 'Roblox Studio file association not found. Install Roblox Studio first.'
}
