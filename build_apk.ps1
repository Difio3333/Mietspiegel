# Builds the release APKs.
#   .\build_apk.ps1            build only
#   .\build_apk.ps1 -Install   build, then install on the phone connected by USB
param([switch]$Install)

$ErrorActionPreference = 'Stop'
$bin = 'C:\Users\frido\flutter\bin'
$apk = 'build\app\outputs\flutter-apk\app-arm64-v8a-release.apk'

function Invoke-Step([string]$Name, [scriptblock]$Command) {
    Write-Host "== $Name" -ForegroundColor Cyan
    & $Command
    if ($LASTEXITCODE -ne 0) { throw "$Name failed (exit code $LASTEXITCODE)." }
}

Push-Location (Join-Path $PSScriptRoot 'app')
try {
    Invoke-Step 'Sync Mietspiegel data' { & "$bin\dart.bat" run tool/sync_assets.dart }
    Invoke-Step 'Build APKs' { & "$bin\flutter.bat" build apk --release --split-per-abi }
    Write-Host "APK for most phones: $(Join-Path (Get-Location) $apk)" -ForegroundColor Green
    if ($Install) {
        Invoke-Step 'Install on phone' { & "$bin\flutter.bat" install --release "--use-application-binary=$apk" }
    }
}
finally {
    Pop-Location
}
