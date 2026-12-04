# MOMENT

**Your moments, beautifully organized.**

MOMENT is an offline-first, privacy-focused Android Gallery application built with Flutter and native Kotlin `MediaStore` integration. It pairs a minimalist, Apple-inspired interface with true hardware-backed privacy and smooth local media management.

---

## Features

- **Photos Timeline**: Chronological date-grouped grid with 3-column and 4-column density modes, asynchronous disk-and-memory-cached thumbnails, and fast edge-to-edge scrolling.
- **Albums & Custom Collections**: Browse device MediaStore folders alongside persistent user-created custom albums (create, rename, delete, add multiple photos without duplicating files, and single-prompt batch moves via `MediaStore.createWriteRequest()`).
- **Explore, Search & Memories**: Instant offline search, type/date filtering, smart collections, On-This-Day Memories, and a multi-stage Duplicate Photo & Video Finder.
- **Private Vault**: AES-256-GCM encryption backed by `AndroidKeyStore`, encrypted `.mvthumb` thumbnails, 600,000-iteration PBKDF2-HMAC-SHA256 PIN verification, optional biometrics (`androidx.biometric`), and automatic locking with temporary cache cleanup when backgrounded.
- **Photo Viewer, Editor & Looping Video Player**: Pinch-to-zoom photo viewer, non-destructive photo editor (crop, rotate, flip, brightness, contrast), and continuous looping local video playback.
- **Recently Deleted (Trash)**: Scoped-storage-compliant move to trash, restore, and permanent deletion with system consent.
- **Themes & Accessibility**: Light, Warm Charcoal Dark (`#161514`), and True AMOLED (`#000000`) themes with Plus Jakarta Sans typography and global Reduce Motion support.

---

## Screenshots
<img width="1080" height="2301" alt="Screenshot_20261204_130600" src="https://github.com/user-attachments/assets/6288820f-ee0b-4fe1-a272-1d348d541000" />
<img width="1080" height="2301" alt="Screenshot_20261204_130548" src="https://github.com/user-attachments/assets/e050623c-4786-4070-91e3-f8f3e841435a" />
<img width="1080" height="2301" alt="Screenshot_20261204_130536" src="https://github.com/user-attachments/assets/126c2073-87e5-4046-9754-30b3b2634388" />


---

## Tech Stack & Project Details

- **Framework**: Flutter (Dart SDK `^3.14.0`, `material_ui`, `flutter_riverpod`, `shared_preferences`, `video_player`)
- **Native Android**: Kotlin (`MediaStore`, `AndroidKeyStore`, `androidx.biometric`, `androidx.exifinterface`, `androidx.core:core-splashscreen`)
- **Application ID**: `com.moment.moment`
- **Current Version**: `1.0.1+2`
- **Minimum Android SDK**: API `24` (Android 7.0)
- **Target / Compile SDK**: API `36` (Android 16; scoped-storage & granular permissions configured for Android 10–15+)

---

## Privacy & Offline-First Architecture

- **No `INTERNET` permission** in `AndroidManifest.xml`.
- **Zero telemetry, analytics, or cloud uploads**: All media indexing, thumbnails, editing, duplicate scanning, and Vault encryption happen strictly on-device.
- **Backup disabled**: `android:allowBackup="false"` prevents unencrypted cloud backup of private app state.
- **Manual GitHub Updates**: Settings → About Application links directly to the official GitHub Releases page in the user's external browser.

---

## Build & Installation Instructions

### Prerequisites
- Flutter SDK (compatible with Dart `^3.14.0`)
- Android SDK & JDK 17

### 1. Install Dependencies & Run Tests
```bash
flutter pub get
flutter analyze
flutter test
```

### 2. Build Debug APK
```bash
flutter build apk --debug
```

### 3. Build Signed Release APK
> [!IMPORTANT]
> Production signing credentials (`*.jks`, `*.keystore`, `android/key.properties`) are **intentionally excluded** from this repository for security. Debug signing is disabled for release builds in `android/app/build.gradle.kts`.

To build a signed release APK with your own signing identity:

1. Generate or place your release keystore outside version control (for example, `C:\path\to\release.jks`).
2. Create `android/key.properties` (excluded by `.gitignore`):
   ```properties
   storeFile=C:/path/to/release.jks
   keyAlias=your_alias
   storePassword=your_store_password
   keyPassword=your_key_password
   ```
3. Build the release APK:
   ```bash
   flutter build apk --release
   ```
   Output: `build/app/outputs/flutter-apk/app-release.apk`

---

## Developer & Support

- **Developer**: Aashu Kumar
- **Official Repository**: https://github.com/IconicAashu/Moment
- **Telegram**: https://t.me/VCDevlopement
- **Email**: `aashu@hilmail.co`
