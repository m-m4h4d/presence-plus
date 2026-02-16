# Firebase Setup Checklist ✅

Use this checklist to track your Firebase setup progress:

## Pre-Setup

- [ ] Code is clean and running (no errors)
- [ ] App builds successfully
- [ ] Can see role selection screen

## Firebase Console Setup

- [ ] Created Firebase project
- [ ] Added Android app to Firebase
- [ ] Downloaded `google-services.json`
- [ ] Placed `google-services.json` in `android/app/` folder

## Firebase Services

- [ ] Enabled Email/Password authentication
- [ ] Created Firestore database
- [ ] Set Firestore security rules

## Testing

- [ ] Run `flutter clean`
- [ ] Run `flutter pub get`
- [ ] Run `flutter run`
- [ ] App starts without Firebase errors

## Account Creation

- [ ] Created teacher test account
- [ ] Created student test account
- [ ] Verified accounts in Firebase Console → Authentication

## Cross-Role Testing

- [ ] Tried teacher email in student login (should show error)
- [ ] Tried student email in teacher login (should show error)
- [ ] Both errors show correct messages

## Final Verification

- [ ] Teacher login works → goes to Teacher Screen
- [ ] Student login works → goes to Student Screen
- [ ] Can see user data in Firestore Database
- [ ] Each user has correct role field

---

## Current Status

**✅ Code Status**: All code is implemented and error-free **⏳ Firebase
Status**: Needs configuration (follow FIREBASE_SETUP.md)

---

## Quick Commands

```bash
# Clean build
flutter clean

# Get dependencies
flutter pub get

# Run app
flutter run

# Check for errors
flutter analyze
```

---

## File Locations to Verify

```
✅ lib/main.dart - Firebase initialized
✅ lib/services/auth_service.dart - Auth logic
✅ lib/screens/auth/teacher_login_screen.dart - Teacher login
✅ lib/screens/auth/student_login_screen.dart - Student login
✅ lib/screens/auth/teacher_signup_screen.dart - Teacher signup
✅ lib/screens/auth/student_signup_screen.dart - Student signup
✅ android/app/build.gradle.kts - Firebase plugin added
✅ android/settings.gradle.kts - Google services plugin added
⏳ android/app/google-services.json - NEEDS TO BE ADDED BY YOU
```

---

## Next Steps

1. Follow **FIREBASE_SETUP.md** step by step
2. Download `google-services.json` from Firebase Console
3. Place it in `android/app/` folder
4. Run the app
5. Test authentication!
