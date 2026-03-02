# Bluetooth Attendance Testing Guide

## 🎯 Quick Start Testing

### Prerequisites
- 2 Android devices (or 1 Android + 1 iOS)
- Both devices have Bluetooth capability
- App installed on both devices
- Internet connection for Firebase authentication

### Step-by-Step Test

#### 1. Setup Student Device

```
1. Open the app
2. Select "Student" role
3. Sign up/Login with email
4. Complete profile:
   - Name: "Test Student"
   - Roll Number: "TEST001"
   - Email: (auto-filled)
5. You'll see the Student Home screen
```

#### 2. Setup Teacher Device

```
1. Open the app
2. Select "Teacher" role
3. Sign up/Login with different email
4. Create a class:
   - Class Name: "Test Class"
   - Section: "A"
   - Semester: "Spring 2024"
5. Open "Manage Classes"
6. Tap on "Test Class"
7. Tap "Enroll Students"
8. Enter student email and enroll
```

#### 3. Test Broadcasting (Student Side)

```
1. On student device, tap "Start Broadcasting"
2. Grant permissions when asked:
   - Bluetooth Advertise ✓
   - Bluetooth Connect ✓
   - Location ✓
3. Status should change to "BROADCASTING ACTIVE" (green)
4. Keep app open and in foreground
```

**Expected Result**: Green status card showing "BROADCASTING ACTIVE"

#### 4. Test Scanning (Teacher Side)

```
1. On teacher device, open "Test Class"
2. Tap "Take Attendance"
3. Tap "Start Scanning" button
4. Grant permissions when asked:
   - Bluetooth Scan ✓
   - Bluetooth Connect ✓
   - Location ✓
5. Wait 5-10 seconds
6. Student should appear in the list
7. Student should be auto-marked present (green card with "Auto" badge)
```

**Expected Result**: Student appears with green background and "Auto" badge

#### 5. Verify Manual Controls

```
1. Tap the X button on the detected student
2. Student should turn gray (absent)
3. Tap the ✓ button
4. Student should turn green again (present)
5. Badge should show "Manual" instead of "Auto"
```

#### 6. Test Scan Restart

```
1. Keep scanning for 45+ seconds
2. You should see a brief "Restarting scan..." message
3. Detection should continue working
4. This clears the Bluetooth cache automatically
```

#### 7. Finish Attendance

```
1. Tap "Stop Scanning"
2. Tap "Finish Attendance"
3. Confirm in dialog
4. You should see the Attendance Summary screen
5. Verify student is marked present
```

## 🧪 Advanced Testing Scenarios

### Test 1: Multiple Students

```
Setup:
- 3+ student devices
- All broadcasting simultaneously
- 1 teacher device scanning

Expected:
- All students detected within 10-15 seconds
- All auto-marked present
- No duplicates
- Scan restart doesn't lose students
```

### Test 2: Distance Testing

```
Setup:
- Student broadcasting
- Teacher scanning
- Gradually increase distance

Expected:
- Detection works up to ~10 meters
- Signal strength indicator shows weaker signal
- Detection fails beyond 10-15 meters
- Detection resumes when back in range
```

### Test 3: Bluetooth Off/On

```
Test A - Student Side:
1. Start broadcasting
2. Turn Bluetooth off
3. Turn Bluetooth back on
4. Restart broadcasting
5. Should work normally

Test B - Teacher Side:
1. Start scanning
2. Turn Bluetooth off
3. Turn Bluetooth back on
4. Restart scanning
5. Should detect students again
```

### Test 4: Location Services

```
Android Only:
1. Start scanning
2. Turn off Location services
3. Scanning should fail with warning
4. Turn Location back on
5. Restart scanning
6. Should work normally
```

### Test 5: Battery Saver Mode

```
Setup:
- Enable battery saver on student device
- Start broadcasting
- Scan from teacher device

Expected:
- May have reduced reliability
- Recommend disabling battery saver
- Test with battery saver off for comparison
```

### Test 6: Background/Foreground

```
Test A - Student in Background:
1. Start broadcasting
2. Switch to another app
3. Teacher scans
4. Detection may be unreliable
5. Bring app to foreground
6. Detection should improve

Test B - Teacher in Background:
1. Start scanning
2. Switch to another app
3. Scanning may stop
4. Bring app to foreground
5. Restart scanning
```

## 📊 Performance Benchmarks

### Expected Timings
- Broadcasting start: < 2 seconds
- Scanning start: < 2 seconds
- First detection: 5-15 seconds
- Scan restart interval: 45 seconds
- Detection range: 5-10 meters optimal

### Success Criteria
- ✅ 95%+ detection rate within 10 meters
- ✅ < 15 second detection time
- ✅ No false positives (wrong students)
- ✅ Scan restart works automatically
- ✅ Manual override works 100%

## 🐛 Common Issues & Solutions

### Issue 1: Student Not Detected

**Symptoms**: Teacher scanning but student doesn't appear

**Checklist**:
- [ ] Student is broadcasting (green status)
- [ ] Bluetooth enabled on both devices
- [ ] Location services enabled (Android)
- [ ] Devices within 10 meters
- [ ] No obstacles between devices
- [ ] Battery saver disabled
- [ ] App in foreground on both devices

**Solution**:
1. Stop broadcasting on student
2. Stop scanning on teacher
3. Restart broadcasting
4. Restart scanning
5. Wait 10-15 seconds

### Issue 2: Permissions Denied

**Symptoms**: "Permissions required" error

**Solution**:
1. Go to device Settings
2. Apps → Presence+
3. Permissions
4. Enable:
   - Bluetooth (or Nearby Devices on Android 12+)
   - Location
5. Restart app

### Issue 3: Location Services Disabled

**Symptoms**: "Enable Location services" warning

**Solution** (Android):
1. Swipe down notification panel
2. Tap Location icon to enable
3. Or go to Settings → Location → Enable
4. Restart scanning

### Issue 4: Scanning Stops Automatically

**Symptoms**: Scan button shows "Start Scanning" after a while

**Solution**:
- This is normal after 30 seconds
- Scan auto-restarts every 45 seconds
- If it doesn't restart, tap "Start Scanning" again

### Issue 5: Poor Detection Range

**Symptoms**: Only detects when very close (< 2 meters)

**Possible Causes**:
- Obstacles (walls, furniture)
- Bluetooth interference
- Low-end device limitations
- Battery saver mode

**Solution**:
1. Remove obstacles
2. Move closer
3. Disable battery saver
4. Restart both devices

## 📱 Device Compatibility Testing

### Recommended Test Devices

**High Priority**:
- Samsung Galaxy (A series, S series)
- Xiaomi/Redmi (common in many markets)
- Huawei (if available)
- Google Pixel
- OnePlus

**Medium Priority**:
- Oppo
- Vivo
- Realme
- Motorola

**iOS**:
- iPhone 6S or newer
- iOS 12 or newer

### Known Limitations

**Very Old Devices** (pre-2015):
- May not support BLE peripheral mode
- Student broadcasting may not work
- Teacher scanning should work

**Manufacturer Restrictions**:
- Xiaomi: Aggressive battery optimization
- Huawei: Background restrictions
- Samsung: May need "Optimize battery usage" disabled

## ✅ Test Checklist

### Basic Functionality
- [ ] Student can start broadcasting
- [ ] Student can stop broadcasting
- [ ] Teacher can start scanning
- [ ] Teacher can stop scanning
- [ ] Student detected automatically
- [ ] Auto-marking works
- [ ] Manual marking works
- [ ] Manual unmarking works
- [ ] Finish attendance works
- [ ] Attendance summary shows correct data

### Permissions
- [ ] Bluetooth permission requested
- [ ] Location permission requested
- [ ] Permissions work on Android 12+
- [ ] Permissions work on Android 11-
- [ ] Location services check works
- [ ] Helpful error messages shown

### Reliability
- [ ] Scan auto-restart works (45 sec)
- [ ] Multiple students detected
- [ ] No duplicate detections
- [ ] Works after Bluetooth off/on
- [ ] Works after Location off/on
- [ ] Detection range 5-10 meters

### UI/UX
- [ ] Broadcasting status clear
- [ ] Scanning status clear
- [ ] Help dialogs informative
- [ ] Error messages helpful
- [ ] Statistics accurate
- [ ] Student list updates in real-time

### Edge Cases
- [ ] Works with battery saver (reduced reliability OK)
- [ ] Works in background (reduced reliability OK)
- [ ] Handles permission denial gracefully
- [ ] Handles Bluetooth off gracefully
- [ ] Handles Location off gracefully
- [ ] No crashes on any scenario

## 📝 Test Report Template

```
Test Date: ___________
Tester: ___________

Devices Used:
- Student: ___________
- Teacher: ___________

Test Results:
[ ] Basic broadcasting: PASS / FAIL
[ ] Basic scanning: PASS / FAIL
[ ] Auto-detection: PASS / FAIL
[ ] Manual controls: PASS / FAIL
[ ] Multiple students: PASS / FAIL
[ ] Distance test: PASS / FAIL
[ ] Scan restart: PASS / FAIL

Issues Found:
1. ___________
2. ___________
3. ___________

Notes:
___________
___________
___________
```

## 🚀 Production Readiness

Before deploying to production:

1. **Test on Real Devices**: Emulators don't support BLE properly
2. **Test Multiple Devices**: At least 5-10 students simultaneously
3. **Test Different Manufacturers**: Samsung, Xiaomi, Huawei, etc.
4. **Test Different Android Versions**: Android 11, 12, 13, 14
5. **Test in Real Classroom**: Actual environment with obstacles
6. **Test Battery Impact**: Monitor battery drain during use
7. **Test Network Issues**: Ensure works with poor internet
8. **User Acceptance Testing**: Get feedback from real teachers/students

## 📞 Support

If tests fail:
1. Check `BLUETOOTH_IMPLEMENTATION.md` for technical details
2. Review `IMPLEMENTATION_SUMMARY.md` for overview
3. Verify Android permissions in `AndroidManifest.xml`
4. Check device compatibility
5. Review console logs for errors

---

**Happy Testing!** 🎉
