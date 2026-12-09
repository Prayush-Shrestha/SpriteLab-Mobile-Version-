# Builds SpriteLab Mobile APK keeping all Gradle & temp caches strictly on D: drive
$ErrorActionPreference = "Stop"

$root = "D:\DesktopPets\mobile-version"
New-Item -ItemType Directory -Force "$root\.gradle-cache", "$root\.tmp" | Out-Null

$env:GRADLE_USER_HOME = "$root\.gradle-cache"
$env:TEMP = "$root\.tmp"
$env:TMP = "$root\.tmp"

Set-Location $root
flutter build apk --release

Copy-Item "$root\build\app\outputs\flutter-apk\app-release.apk" "$root\SpriteLab-Mobile.apk" -Force
Write-Host ""
Write-Host "APK ready at: $root\SpriteLab-Mobile.apk" -ForegroundColor Green
