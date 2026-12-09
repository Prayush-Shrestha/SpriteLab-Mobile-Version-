@echo off
set ANDROID_AVD_HOME=D:\flutter\avd
set TEMP=D:\DesktopPets\mobile-version\.tmp
set TMP=D:\DesktopPets\mobile-version\.tmp
del /f /q "D:\flutter\avd\Pixel_6.avd\*.lock" 2>nul
start "" "D:\flutter\android-sdk\emulator\emulator.exe" -avd Pixel_6 -no-snapshot-load -no-boot-anim
