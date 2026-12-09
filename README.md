# SpriteLab Mobile

The native mobile version of **SpriteLab** built with **Flutter** (Android & iOS) in `D:\DesktopPets\mobile-version`.

## Install on Your Android Phone

1. Copy **`D:\DesktopPets\mobile-version\SpriteLab-Mobile.apk`** to your Android phone (via USB, WhatsApp, Google Drive, or Nearby Share).
2. Tap `SpriteLab-Mobile.apk` on your phone and allow **"Install from unknown sources"** if prompted.
3. Open **SpriteLab** and enjoy all 14 talking, blinking pixel-art companions + custom PNG pet uploads!

## Features

- **14 Built-In Companions + Custom PNG Uploader** (pick any image from your phone gallery)
- **Live Interactive Playground**:
  - **Drag & Drop** anywhere on screen (stays right where you drop it in **Stay Mode**, or switch to **Roam Mode**)
  - **Tap** to jump, talk aloud (`flutter_tts`), blink, and burst particles (`+8 XP`)
  - **Double-Tap** for a **360° Super Trick Flip** with haptic feedback (`+12 XP`)
  - **Throw Bouncy Ball (`🎾`)** with 60 FPS chase & catch physics (`+15 XP`)
  - **Feed Favorite Snack**, **Make Pet Say Anything**, **Study Buddy 25m/5m Timer**, **Size S/M/L**, **Nap/Wake**, and **Lv. / XP / ♥ Happiness** tracking
- **Local Auth + Google Account Picker** (all progress & custom pets saved locally on your phone)

## Run or Rebuild Locally

```powershell
cd D:\DesktopPets\mobile-version
flutter pub get
flutter run
flutter build apk --release
```
