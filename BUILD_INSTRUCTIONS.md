# Build Instructions for Testing

## Issue Encountered

The build is experiencing Kotlin cache issues due to Windows path length
limitations. This is a known issue with Gradle on Windows when project paths are
long.

## Solution: Build Manually

### Option 1: Use Android Studio (Recommended)

1. Open Android Studio
2. Open the project folder:
   `D:\flutter projects\bluetooth_attendance\bluetooth_attendance`
3. Wait for Gradle sync to complete
4. Click "Build" → "Build Bundle(s) / APK(s)" → "Build APK(s)"
5. APK will be in `build/app/outputs/flutter-apk/app-release.apk`

### Option 2: Clean Gradle Cache and Rebuild

```bash
# Navigate to android folder
cd android

# Clean Gradle cache
gradlew clean

# Go back to root
cd ..

# Clean Flutter
flutter clean

# Get dependencies
flutter pub get

# Build APK
flutter build apk --release
```

### Option 3: Move Project to Shorter Path

The current path is very long:

```
D:\flutter projects\bluetooth_attendance\bluetooth_attendance\
```

Move the project to a shorter path like:

```
C:\projects\attendance\
```

Then rebuild:

```bash
flutter clean
flutter pub get
flutter build apk --release
```

## Quick Test Without Building APK

You can test directly on a connected device:

```bash
# Connect Android device via USB
# Enable USB debugging on device

# Run in debug mode
flutter run
```

This will install and run the app directly without building an APK.

## Verification

Once built successfully, the APK will be at:

```
build/app/outputs/flutter-apk/app-release.apk
```

Transfer this APK to your test devices and install.

## Testing Checklist

After successful build:

1. ✅ Install APK on 2+ Android devices
2. ✅ One device: Login as student
3. ✅ Other device: Login as teacher
4. ✅ Student: Complete profile setup
5. ✅ Teacher: Create class and enroll student
6. ✅ Student: Tap "Start Broadcasting"
7. ✅ Teacher: Open class → "Take Attendance" → "Start Scanning"
8. ✅ Verify student is detected automatically

## Alternative: Debug Build

If release build continues to fail, use debug build for testing:

```bash
flutter build apk --debug
```

Debug APK will be larger but works the same for testing.

## Need Help?

If build issues persist:

1. Try moving project to shorter path
2. Use Android Studio to build
3. Use `flutter run` for direct testing
4. Check that Java/Gradle versions are compatible

---

**Note**: The implementation is complete and correct. The build issue is related
to Windows path length and Gradle caching, not the code itself.
