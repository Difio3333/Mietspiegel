# Builds the release APK (one file for all phones) and opens its folder.
#   .\build_apk.ps1            build the APK
#   .\build_apk.ps1 -Install   build the APK, then install it on the phone connected by USB
#   .\build_apk.ps1 -Bundle    build the AAB for Google Play instead (needs the upload key)
param([switch]$Install, [switch]$Bundle)

$ErrorActionPreference = 'Stop'
$bin = 'C:\Users\frido\flutter\bin'
$apk = 'build\app\outputs\flutter-apk\app-release.apk'
$aab = 'build\app\outputs\bundle\release\app-release.aab'

function Invoke-Step([string]$Name, [scriptblock]$Command) {
    Write-Host "== $Name" -ForegroundColor Cyan
    & $Command
    if ($LASTEXITCODE -ne 0) { throw "$Name failed (exit code $LASTEXITCODE)." }
}

Push-Location (Join-Path $PSScriptRoot 'app')
try {
    $hasKey = Test-Path 'android\key.properties'
    if ($Bundle -and -not $hasKey) {
        throw 'app\android\key.properties is missing. Google Play needs a bundle signed with the upload key (see docs\release-signing.md).'
    }
    if (-not $hasKey) { Write-Host 'No upload key found: signing with the debug key (fine for testing on your phone).' -ForegroundColor Yellow }

    Invoke-Step 'Sync Mietspiegel data' { & "$bin\dart.bat" run tool/sync_assets.dart }
    if ($Bundle) {
        Invoke-Step 'Build app bundle' { & "$bin\flutter.bat" build appbundle --release }
        $out = Join-Path (Get-Location) $aab
    } else {
        Invoke-Step 'Build APK' { & "$bin\flutter.bat" build apk --release }
        $out = Join-Path (Get-Location) $apk
    }
    Write-Host "Output: $out" -ForegroundColor Green
    Start-Process explorer.exe "/select,`"$out`""
    if ($Install -and -not $Bundle) {
        Invoke-Step 'Install on phone' { & "$bin\flutter.bat" install --release "--use-application-binary=$apk" }
    }
}
finally {
    Pop-Location
}
