$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Tools = Join-Path $Root '.tools'
$Archive = Join-Path $Tools 'rojo-7.8.1-windows-x86_64.zip'
$Exe = Join-Path $Tools 'rojo.exe'
$Expected = '24e97b03021afe7a24f32823098bb32b050f79b861d2eeb7247c1e491f146ee4'
$Url = 'https://github.com/rojo-rbx/rojo/releases/download/v7.8.1/rojo-7.8.1-windows-x86_64.zip'
New-Item -ItemType Directory -Force -Path $Tools | Out-Null
if (-not (Test-Path $Archive) -or (Get-FileHash $Archive -Algorithm SHA256).Hash -ne $Expected) {
    $Temp = "$Archive.download"
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $Temp
        if ((Get-FileHash $Temp -Algorithm SHA256).Hash -ne $Expected) { throw 'Rojo archive checksum mismatch.' }
        Move-Item -Force $Temp $Archive
    } finally { if (Test-Path $Temp) { Remove-Item $Temp -Force } }
}
# Extract verified release each time to ensure the executable matches its archive.
Expand-Archive -Path $Archive -DestinationPath $Tools -Force
if (-not (Test-Path $Exe)) { throw "Rojo was not found inside the verified archive." }
& $Exe --version
if ($LASTEXITCODE -ne 0) { throw 'Rojo failed to run.' }
