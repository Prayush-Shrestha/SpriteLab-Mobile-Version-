# Auto-starts Pixel 6 (if not running) and runs SpriteLab Mobile using 100% D: drive storage
$ErrorActionPreference = "Stop"

$root = "D:\DesktopPets\mobile-version"
New-Item -ItemType Directory -Force "$root\.gradle-cache", "$root\.tmp" | Out-Null

$env:GRADLE_USER_HOME = "$root\.gradle-cache"
$env:ANDROID_AVD_HOME = "D:\flutter\avd"
$env:TEMP = "$root\.tmp"
$env:TMP = "$root\.tmp"

$devices = (adb devices) -join "`n"
if ($devices -notmatch "emulator-5554\s+device") {
    Write-Host "Starting Pixel 6 Emulator from D:\flutter\avd..." -ForegroundColor Cyan
    Remove-Item "D:\flutter\avd\Pixel_6.avd\*.lock" -Force -ErrorAction SilentlyContinue
    Start-Process -FilePath "D:\flutter\android-sdk\emulator\emulator.exe" -ArgumentList "-avd","Pixel_6","-no-snapshot-load","-no-boot-anim" -WindowStyle Normal
    adb wait-for-device
    Write-Host "Waiting for Android to finish booting..." -ForegroundColor Yellow
    $tries = 0
    while ($tries -lt 60) {
        $boot = (adb shell getprop sys.boot_completed 2>$null)
        if ($boot -and $boot.Trim() -eq "1") { break }
        Start-Sleep -Seconds 2
        $tries++
    }
    Write-Host "Pixel 6 is ready!" -ForegroundColor Green
}

Set-Location $root
flutter run -d emulator-5554
