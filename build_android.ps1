param(
    [ValidateSet("apk", "aab", "both")]
    [string]$Target = "both",
    [string]$GodotPath = "godot",
    [string]$KeystoreAlias = "duality"
)

$ErrorActionPreference = "Stop"
$ProjectDir = $PSScriptRoot
$BuildDir = Join-Path $ProjectDir "build"
$KeystorePath = Join-Path $ProjectDir "duality.keystore"
$PresetsPath = Join-Path $ProjectDir "export_presets.cfg"
$BackupPath = Join-Path $ProjectDir "export_presets.cfg.bak"

if (-not (Test-Path $KeystorePath)) {
    throw "Release keystore not found at $KeystorePath"
}

New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null

# Check Godot executable
$GodotCmd = Get-Command $GodotPath -ErrorAction SilentlyContinue
if (-not $GodotCmd) {
    throw "Godot binary not found at '$GodotPath'. Pass -GodotPath 'C:\path\to\Godot_v4.x_win64.exe'"
}

Write-Host "Using Godot: $($GodotCmd.Source)" -ForegroundColor Cyan
Copy-Item -Force $PresetsPath $BackupPath

try {
    if ($Target -eq "apk" -or $Target -eq "both") {
        Write-Host "`n[1/2] Exporting Release APK..." -ForegroundColor Yellow
        (Get-Content $PresetsPath) `
            -replace 'gradle_build/export_format=\d+', 'gradle_build/export_format=0' `
            | Set-Content $PresetsPath
        & $GodotCmd.Source --headless --path $ProjectDir --export-release "Android" (Join-Path $BuildDir "DUALITY.apk")
        Write-Host "APK ready: $(Join-Path $BuildDir 'DUALITY.apk')" -ForegroundColor Green
    }

    if ($Target -eq "aab" -or $Target -eq "both") {
        Write-Host "`n[2/2] Exporting Release AAB (Google Play)..." -ForegroundColor Yellow
        (Get-Content $PresetsPath) `
            -replace 'gradle_build/use_gradle_build=false', 'gradle_build/use_gradle_build=true' `
            -replace 'gradle_build/export_format=\d+', 'gradle_build/export_format=1' `
            | Set-Content $PresetsPath
        & $GodotCmd.Source --headless --path $ProjectDir --export-release "Android" (Join-Path $BuildDir "DUALITY.aab")
        Write-Host "AAB ready: $(Join-Path $BuildDir 'DUALITY.aab')" -ForegroundColor Green
    }
}
finally {
    # Always restore original export_presets.cfg
    Move-Item -Force $BackupPath $PresetsPath
}
