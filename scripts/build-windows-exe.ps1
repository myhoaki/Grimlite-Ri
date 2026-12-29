[CmdletBinding()]
param(
    [ValidateSet("debug", "release")]
    [string]$Profile = "release",

    [switch]$Zip,
    [switch]$NoBuild,
    [switch]$Run
)

$ErrorActionPreference = "Stop"

$RootDir = Split-Path -Parent $PSScriptRoot
Set-Location $RootDir

$VersionMatch = Select-String -Path (Join-Path $RootDir "Cargo.toml") -Pattern '^version\s*=\s*"([^"]+)"' | Select-Object -First 1
if (-not $VersionMatch) {
    throw "Failed to read workspace version from Cargo.toml"
}
$Version = "v$($VersionMatch.Matches.Groups[1].Value)"

if (-not $NoBuild) {
    Write-Host "==> Building grimlite-ri.exe ($Profile)..."
    $CargoArgs = @(
        "build", "-p", "grimlite-ri",
        "--manifest-path", (Join-Path $RootDir "Cargo.toml"),
        "--no-default-features",
        "--features", "software_video,external_video,lzma,jpegxr"
    )
    if ($Profile -eq "release") {
        $CargoArgs += "--release"
    }
    & cargo @CargoArgs
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
}

$TargetOutDir = Join-Path $RootDir (Join-Path "target" $Profile)
$StageDir = Join-Path $RootDir (Join-Path "dist" (Join-Path "windows" $Profile))
if (Test-Path $StageDir) {
    Remove-Item -Path $StageDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path (Join-Path $StageDir "licenses") | Out-Null
Copy-Item -Path (Join-Path $RootDir "LICENSE") -Destination $StageDir -Force
Copy-Item -Path (Join-Path $RootDir "THIRD-PARTY-NOTICES.md") -Destination $StageDir -Force
$RuffleLicense = Join-Path $RootDir "ruffle\LICENSE.md"
if (Test-Path $RuffleLicense) {
    Copy-Item -Path $RuffleLicense -Destination (Join-Path $StageDir "licenses\RUFFLE-LICENSE.md") -Force
}
$OpenH264License = Join-Path $RootDir "app\assets\OpenH264-license.txt"
if (Test-Path $OpenH264License) {
    Copy-Item -Path $OpenH264License -Destination (Join-Path $StageDir "licenses\OpenH264-license.txt") -Force
}

$AppExe = Join-Path $TargetOutDir "grimlite-ri.exe"
if (-not (Test-Path $AppExe)) {
    throw "Binary not found at $AppExe"
}
Copy-Item -Path $AppExe -Destination $StageDir -Force

$BotsSrc = Join-Path $RootDir "bots"
if (Test-Path $BotsSrc) {
    $BotsDst = Join-Path $StageDir "bots"
    Copy-Item -Path $BotsSrc -Destination $BotsDst -Recurse -Force
    Get-ChildItem -Path $BotsDst -Filter ".DS_Store" -Recurse -Force | Remove-Item -Force -ErrorAction SilentlyContinue
}

Write-Host "==> Staged output: $StageDir"

if ($Zip) {
    $DistDir = Join-Path $RootDir "dist"
    New-Item -ItemType Directory -Force -Path $DistDir | Out-Null

    $AppZip = Join-Path $DistDir "grimlite-ri-$Version-windows-x64.zip"
    $AppItems = @(
        (Join-Path $StageDir "grimlite-ri.exe"),
        (Join-Path $StageDir "LICENSE"),
        (Join-Path $StageDir "THIRD-PARTY-NOTICES.md"),
        (Join-Path $StageDir "licenses")
    )
    $StagedBots = Join-Path $StageDir "bots"
    if (Test-Path $StagedBots) {
        $AppItems += $StagedBots
    }
    Compress-Archive -Path $AppItems -DestinationPath $AppZip -Force
    Write-Host "==> Created archive: $AppZip"
}

if ($Run) {
    $ExeToRun = Join-Path $StageDir "grimlite-ri.exe"
    Write-Host "==> Launching $ExeToRun..."
    Start-Process -FilePath $ExeToRun -WorkingDirectory $StageDir
}
