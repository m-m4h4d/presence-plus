# Quick Test Guide - 5 Minutes

## Build & Install

```bash
flutter clean
flutter pub get
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk
```

## Test 1: Student Broadcasting (2 minutes)

**Device:** Nokia or Samsung

1. Open app → Login as student
2. Complete profile if needed
3. Tap **"Start Broadcasting"** button
4. ✅ Should see: "Broadcasting! Keep app open"
5. ✅ Status card turns GREEN
6. ✅ Shows "BROADCASTING ACTIVE"
7. ❌ NO errors or crashes

**If error:** Check logcat: `adb logcat | grep MainActivity`

---

## Test 2: Teacher Scanning (3 minutes)

**Devices:** Oppo A53 (teacher) + Nokia/Samsung (student)

**Student device:**

- Keep "Start Broadcasting" active (green status)

**Teacher device:**

1. Open app → Login as teacher
2. Select class → Tap **"Take Attendance"**
3. See list of students (all gray/absent)
4. Tap **"Start Scanning (BLE)"** button
5. ✅ Should see: "Scanning for students... (60 seconds)"
6. ✅ Button turns RED "Stop Scanning (BLE)"
7. **Wait 10-60 seconds**
8. ✅ Student card turns GREEN
9. ✅ "Auto" badge appears
10. ✅ Present count increases
11. ✅ After 60s: "Scan complete! Detected 1 student(s)"

**If student not detected:**

- Check student is broadcasting (green status)
- Check both devices have Bluetooth ON
- Move devices closer (< 10 meters)
- Check logcat on both devices

---

## Expected Results

### ✅ Success:

- Student broadcasts without errors
- Teacher detects student within 60 seconds
- Student marked present with "Auto" badge
- No crashes or null pointer exceptions

### ❌ Failure:

- Student app crashes on "Start Broadcasting"
- Teacher doesn't detect student after 60 seconds
- Null pointer exceptions in logcat

---

## Quick Debug

### Student not broadcasting:

```bash
adb logcat | grep "MainActivity.*advertis"
```

Should see: "BLE advertising started successfully"

### Teacher not detecting:

```bash
adb logcat | grep "flutter.*FFF0"
```

Should see service data with student ID

### Check permissions:

```bash
adb shell dumpsys package com.example.bluetooth_attendance | grep "BLUETOOTH\|LOCATION"
```

All should show "granted=true"

---

## Success Criteria

- ✅ 90%+ detection rate (9 out of 10 tests)
- ✅ No crashes or errors
- ✅ Works on all 3 devices (Oppo, Nokia, Samsung)
- ✅ Detection within 60 seconds

---

## If It Works:

🎉 **Congratulations!** Your BLE attendance system is working!

Next steps:

- Test with multiple students
- Test in real classroom
- Adjust scan duration if needed (currently 60s)

---

## If It Doesn't Work:

1. Check FINAL_VERIFICATION.md for detailed troubleshooting
2. Run diagnostic commands
3. Check logcat for specific errors
4. Verify permissions are granted
5. Try moving devices closer

---

## Quick Stats

- **Build time:** 2-3 minutes
- **Test time:** 5 minutes
- **Expected detection:** 90-95%
- **Scan duration:** 60 seconds
- **Detection range:** 10-15 meters
