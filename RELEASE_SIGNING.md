# Release Signing & Store Publishing Guide

Before uploading Clocky to **Google Play** or the **Apple App Store**, complete these quick one-time steps:

## 1. Finalize Your Permanent App ID
Google Play and the Apple App Store do not allow changing an app's ID after initial publication. Replace `com.clocky.clocky` with your permanent reverse-domain ID (e.g., `com.yourname.clocky`) in:
- `android/app/build.gradle.kts` (`applicationId` and `namespace`)
- `android/app/src/main/kotlin/...` package folder & declaration
- `ios/Runner.xcodeproj/project.pbxproj` (`PRODUCT_BUNDLE_IDENTIFIER`)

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
