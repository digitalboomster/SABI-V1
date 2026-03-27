# iOS Build Fix - Pod Dependency Conflict

## Issue
There's a dependency conflict between `google_sign_in_ios` (requires GoogleUtilities 8.0) and Firebase (requires GoogleUtilities 7.12).

## Temporary Workaround

Until Firebase updates to support GoogleUtilities 8.0, you can:

### Option 1: Use Flutter Run (Recommended)
```bash
flutter run -d ios
```
This bypasses the pod install issue and the `-G` flag fix in the Podfile will still apply.

### Option 2: Temporarily Remove Google Sign-In
If you need to build without Google Sign-In:

1. Comment out `google_sign_in: ^6.1.6` in `pubspec.yaml`
2. Run `flutter pub get`
3. Run `cd ios && pod install`
4. Build normally

### Option 3: Wait for Firebase Update
Firebase SDK will eventually support GoogleUtilities 8.0, which will resolve this conflict.

## -G Flag Fix
The Podfile already includes comprehensive fixes for the `-G` flag issue with Xcode 26. These fixes will apply once pods are installed successfully.

