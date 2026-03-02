# BLE Implementation Testing Checklist

## Pre-Testing Setup

### 1. Clean Installation

- [ ] Uninstall old app completely from all test devices
- [ ] Clear app data and cache
- [ ] Install new BLE version
- [ ] Verify `flutter_ble_peripheral` package is installed

### 2. Test Devices

- [ ] Oppo A53 (Teacher device)
- [ ] Nokia (Student device)
- [ ] Samsung S10 (Student device)

## Student Side Testing

### Profile Setup (New Students)

- [ ] Open app and login as student
- [ ] Complete profile with name and roll number
- [ ] Verify NO Bluetooth MAC address field is shown
- [ ] See "Automatic Bluetooth Detection" message
- [ ] Profile saves successfully

### Broadcasting

- [ ] Open student app
- [ ] Tap "Start Broadcasting"
- [ ] If Bluetooth off, dialog appears to enable it
- [ ] Bluetooth enables automatically
- [ ] Status changes to "BROADCASTING ACTIVE"
- [ ] Green status indicator shows
- [ ] Message says "Keep app open during attendance"
- [ ] Tap "Stop Broadcasting" - status changes to gray

### Permissions

- [ ] App requests Bluetooth permissions
- [ ] App requests Location permission (required for BLE on Android)
- [ ] All permissions granted successfully

## Teacher Side Testing

### Scanning Setup

- [ ] Login as teacher
- [ ] Select a class
- [ ] Tap "Take Attendance"
- [ ] See list of enrolled students (all marked absent initially)

### BLE Scanning

- [ ] Tap "Start Scanning (BLE)" button
- [ ] If Bluetooth off, dialog appears to enable it
- [ ] Bluetooth enables automatically
- [ ] Scanning message shows "Scanning for students... (60 seconds)"
- [ ] Button changes to "Stop Scanning (BLE)" with red color

### Auto-Detection

- [ ] Students with broadcasting enabled turn green automatically
- [ ] "Auto" badge appears on detected students
- [ ] Present count updates in real-time
- [ ] No popup notifications (silent detection)
- [ ] After 60 seconds, scan stops automatically
- [ ] Message shows "Scan complete! Detected X student(s)"

### Manual Marking

- [ ] Tap checkmark on absent student - turns green
- [ ] Tap X on present student - turns gray
- [ ] Changes reflect immediately
- [ ] Stats update correctly

### Finish Attendance

- [ ] Tap "Finish Attendance"
- [ ] Confirmation dialog appears
- [ ] Tap "Finish"
- [ ] Navigate to summary screen
- [ ] Summary shows correct counts
- [ ] Can export to Excel

## Cross-Device Testing

### Test Scenario 1: Single Student

- [ ] 1 student broadcasts (Nokia)
- [ ] Teacher scans (Oppo A53)
- [ ] Student detected automatically
- [ ] Marked present with "Auto" badge

### Test Scenario 2: Multiple Students

- [ ] 2 students broadcast (Nokia + Samsung)
- [ ] Teacher scans (Oppo A53)
- [ ] Both students detected
- [ ] Both marked present automatically

### Test Scenario 3: Mixed Detection

- [ ] 1 student broadcasts (Nokia)
- [ ] 1 student doesn't broadcast (Samsung)
- [ ] Teacher scans
- [ ] Broadcasting student detected automatically
- [ ] Non-broadcasting student remains absent
- [ ] Teacher manually marks non-broadcasting student

### Test Scenario 4: Distance Testing

- [ ] Student broadcasts from 5 meters - should detect
- [ ] Student broadcasts from 10 meters - should detect
- [ ] Student broadcasts from 15 meters - may/may not detect
- [ ] Student broadcasts from 20+ meters - should not detect

## Edge Cases

### Bluetooth Issues

- [ ] Student starts broadcasting with Bluetooth off - dialog appears
- [ ] Teacher starts scanning with Bluetooth off - dialog appears
- [ ] Student turns off Bluetooth while broadcasting - stops broadcasting
- [ ] Teacher turns off Bluetooth while scanning - scan stops

### App Lifecycle

- [ ] Student minimizes app while broadcasting - broadcasting continues
- [ ] Student closes app while broadcasting - broadcasting stops
- [ ] Teacher minimizes app while scanning - scanning continues
- [ ] Teacher closes app while scanning - scan stops

### Permission Denials

- [ ] Student denies Bluetooth permission - error message shown
- [ ] Teacher denies Bluetooth permission - error message shown
- [ ] Student denies Location permission - error message shown
- [ ] Teacher denies Location permission - error message shown

## Performance Testing

### Battery Usage

- [ ] Student broadcasts for 5 minutes - check battery drain
- [ ] Teacher scans for 60 seconds - check battery drain
- [ ] Both should use < 1% battery

### Detection Speed

- [ ] Student starts broadcasting
- [ ] Teacher starts scanning
- [ ] Detection happens within 5-10 seconds
- [ ] UI updates immediately

### Reliability

- [ ] Run 10 scans with same students
- [ ] Count successful detections
- [ ] Should be 9-10 out of 10 (90-100% success rate)

## Comparison with Old System

### Old MAC Address System

- Success rate: 0-10%
- Manual discoverable mode required
- Timed out after 2-5 minutes
- Inconsistent across devices

### New BLE System

- Success rate: Should be 90-95%
- Fully automatic
- Works continuously
- Consistent across devices

## Expected Results

✅ **Success Criteria:**

- 90%+ automatic detection rate
- No manual Bluetooth settings needed
- Works on all 3 test devices
- Detection within 10 seconds
- No crashes or errors

❌ **Failure Criteria:**

- < 50% detection rate
- Requires manual Bluetooth settings
- Doesn't work on any device
- Crashes or permission errors

## Troubleshooting

If detection fails:

1. Check if student app is open and broadcasting
2. Check if Bluetooth is enabled on both devices
3. Check if permissions are granted
4. Try restarting both apps
5. Try moving devices closer (< 10 meters)
6. Check Android version (must be 5.0+)

## Rollback Plan

If BLE doesn't work:

1. Copy `student_screen_old_mac.dart` to `student_screen.dart`
2. Copy `take_attendance_screen_old_mac.dart` to `take_attendance_screen.dart`
3. Remove `flutter_ble_peripheral` from `pubspec.yaml`
4. Run `flutter pub get`
5. Rebuild app

## Notes

- BLE requires Location permission on Android (privacy requirement)
- Student app must be open and broadcasting during attendance
- Teacher scan duration is 60 seconds (adjustable in code)
- Detection range is approximately 10-15 meters
- Works best in open spaces (walls reduce range)
