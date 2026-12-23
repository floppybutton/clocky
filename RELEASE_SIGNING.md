# Release Signing & Store Publishing Guide

Before uploading Clocky to **Google Play** or the **Apple App Store**, complete these quick one-time steps:

## 1. Permanent App ID
Clocky is configured with `com.floppybutton.clocky` across Android (`android/app/build.gradle.kts`), iOS (`ios/Runner.xcodeproj/project.pbxproj`), and `codemagic.yaml`. Google Play and the Apple App Store lock this ID permanently after initial publication.

## 2. Generate Your Android Upload Keystore
Run once (store the `.jks` file in a safe backed-up location outside the repo, or inside `android/app/` which is gitignored for `*.jks`):

```powershell
keytool -genkey -v -keystore android/app/upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

## 3. Create `android/key.properties` (Gitignored)
```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

## 4. Build the Signed Android App Bundle (`.aab`)
```powershell
flutter build appbundle --release
```
The Play Store upload artifact will be generated at `build/app/outputs/bundle/release/app-release.aab`.

## 5. In-App Purchase Product IDs (Google Play & App Store Connect)
Create these four **One-time / Non-Consumable** products in both Google Play Console (*Monetize → Products → One-time products*) and App Store Connect (*In-App Purchases*) after uploading your first `.aab`:

| Product ID | Tier Label | Suggested Price |
|---|---|---|
| `clocky_supporter_tier_1` | Standard (pre-selected) | \$2.99 |
| `clocky_supporter_tier_2` | Kind | \$5.00 |
| `clocky_supporter_tier_3` | Generous | \$10.00 |
| `clocky_supporter_tier_4` | Champion | \$15.00 |

Prices can be adjusted anytime in Play Console or App Store Connect — Clocky fetches live localized prices from the store automatically.
