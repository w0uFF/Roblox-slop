$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Logs = Join-Path $env:LOCALAPPDATA 'Roblox\logs'
$Latest = $null
# Parse only this project's explicit CSV markers; never send Studio logs anywhere.
foreach ($Log in (Get-ChildItem -LiteralPath $Logs -File -Filter '*.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 12)) {
    $Rows = $null; $Id = $null; $Header = $null; $Complete = $null
    foreach ($Line in (Get-Content -LiteralPath $Log.FullName)) {
        if ($Line -match 'MLABCSV_BEGIN,([0-9]+)') { $Id = $Matches[1]; $Rows = New-Object 'System.Collections.Generic.List[string]'; $Header = $null }
        elseif ($null -ne $Rows -and $Line -match 'MLABCSV_HEADER,([a-z0-9_,]+)') { $Header = $Matches[1] }
        elseif ($null -ne $Rows -and $Line -match 'MLABCSV_ROW,([0-9.,+-]+,[A-Z]+,[0-9]+)') { $Rows.Add($Matches[1]) }
        elseif ($null -ne $Rows -and $Line -match 'MLABCSV_END,([0-9]+)' -and $Matches[1] -eq $Id -and $Header -and $Rows.Count -gt 0) {
            $Complete = @($Header) + $Rows.ToArray()
            $Rows = $null
        }
    }
    if ($Complete) { $Latest = $Complete; break }
}
if (-not $Latest) { throw 'No complete Movement Lab CSV found. Click CSV log in the playtest and wait for CSV logged, then retry.' }
$OutDir = Join-Path $Root 'build\telemetry'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$Out = Join-Path $OutDir ("MovementLab-" + (Get-Date -Format 'yyyyMMdd-HHmmssfff') + ".csv")
$Latest | Set-Content -LiteralPath $Out -Encoding ASCII
Write-Host "Saved $($Latest.Count - 1) samples: $Out"
Start-Process explorer.exe -ArgumentList "/select,`"$Out`""
