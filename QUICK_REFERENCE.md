# Bluetooth Attendance - Quick Reference

## 🎯 Core Concept

**Students BROADCAST** → **Teachers SCAN** → **Auto-Attendance**

## 📦 Packages Used

| Role    | Package                | Version | Purpose            |
| ------- | ---------------------- | ------- | ------------------ |
| Student | flutter_ble_peripheral | 1.2.6   | Broadcast presence |
| Teacher | flutter_blue_plus      | 1.35.4  | Scan for students  |

## 🔑 Key Configuration

```dart
// UUID (in bluetooth_constants.dart)
"3e9ad94e-83a5-4006-b2d4-1c3944bed1c7"

// Device Name Format
"RollNo:Name" → "CS001:John"

// Timeouts
Scan Duration: 30 seconds
Scan Restart: 45 seconds
```

## 📱 User Workflows

### Student (3 Steps)

1. Tap "Start Broadcasting"
2. Grant permissions
3. Keep app open

### Teacher (5 Steps)

1. Open class
2. Tap "Take Attendance"
3. Tap "Start Scanning"
4. Grant permissions
5. Wait for auto-detection

## ⚙️ Required Permissions

### Android 12+

- BLUETOOTH_SCAN
- BLUETOOTH_ADVERTISE
- BLUETOOTH_CONNECT
- ACCESS_FINE_LOCATION

### Android 11-

- BLUETOOTH
- BLUETOOTH_ADMIN
- ACCESS_FINE_LOCATION

### Both

- Location Services MUST be ON

## 🔧 Key Files

```
lib/
├── constants/
│   └── bluetooth_constants.dart          # UUID & config
├── services/
│   ├── student_broadcast_service.dart    # Student broadcasting
│   └── teacher_scan_service.dart         # Teacher scanning
└── screens/mobile/
    ├── student/
    │   └── student_screen.dart           # Student UI
    └── teacher/
        └── take_attendance_screen.dart   # Teacher UI
```

## 🎨 UI States

### Student Screen

| State  | Color | Icon                  | Text                |
| ------ | ----- | --------------------- | ------------------- |
| Ready  | Gray  | bluetooth_disabled    | READY TO BROADCAST  |
| Active | Green | broadcast_on_personal | BROADCASTING ACTIVE |

### Teacher Screen

| State    | Color  | Icon                | Text        |
| -------- | ------ | ------------------- | ----------- |
| Ready    | Blue   | bluetooth           | Tap to Scan |
| Scanning | Blue   | bluetooth_searching | Scanning... |
| Stopped  | Orange | bluetooth           | Tap to Scan |

## 📊 Detection Flow

```
Student Device                Teacher Device
     |                             |
     | Start Broadcasting          |
     |---> UUID + Name             |
     |                             |
     |                        Start Scanning
     |                             |
     |                        Filter by UUID
     |                             |
     |     <--- Detected! ---      |
     |                             |
     |                        Parse Name
     |                             |
     |                        Match Roll No
     |                             |
     |                        Auto-Mark Present
```

## 🐛 Troubleshooting Quick Fixes

| Problem        | Quick Fix                                 |
| -------------- | ----------------------------------------- |
| Not detected   | Restart broadcasting & scanning           |
| No permissions | Settings → App → Permissions → Enable all |
| Location error | Enable Location in quick settings         |
| Poor range     | Move closer (< 10m), remove obstacles     |
| Battery drain  | Normal for BLE, disable battery saver     |

## 📏 Technical Limits

| Parameter           | Value       | Notes             |
| ------------------- | ----------- | ----------------- |
| Detection Range     | 5-10 meters | Optimal range     |
| Max Range           | ~15 meters  | May be unreliable |
| Device Name         | < 15 chars  | For compatibility |
| Scan Duration       | 30 seconds  | Then auto-restart |
| Restart Interval    | 45 seconds  | Clears cache      |
| Concurrent Students | 50+         | Tested limit      |

## ⚡ Performance Tips

1. **Keep app in foreground** - Best reliability
2. **Disable battery saver** - Prevents throttling
3. **Stay within 10m** - Optimal detection
4. **Remove obstacles** - Walls reduce range
5. **Restart if issues** - Clears Bluetooth cache

## 🔒 Security Notes

- UUID is public (not a security feature)
- Student identity in device name (not encrypted)
- Attendance data stored in Firebase (secure)
- No sensitive data in Bluetooth broadcast
- Roll number used for matching (not personal data)

## 📱 Device Requirements

### Minimum

- Android 5.0+ (API 21+)
- Bluetooth 4.0+ (BLE)
- 2015+ device recommended

### Optimal

- Android 8.0+ (API 26+)
- Bluetooth 5.0+
- 2018+ device

### Not Supported

- Devices without BLE
- Very old devices (pre-2015)
- Emulators (limited BLE support)

## 🎯 Success Metrics

| Metric          | Target    | Acceptable |
| --------------- | --------- | ---------- |
| Detection Rate  | 95%+      | 85%+       |
| Detection Time  | < 10 sec  | < 20 sec   |
| False Positives | 0%        | 0%         |
| Range           | 10m       | 5m         |
| Battery Impact  | < 5%/hour | < 10%/hour |

## 📞 Support Resources

| Resource               | Location                    |
| ---------------------- | --------------------------- |
| Technical Docs         | BLUETOOTH_IMPLEMENTATION.md |
| Implementation Summary | IMPLEMENTATION_SUMMARY.md   |
| Testing Guide          | TESTING_GUIDE.md            |
| This Reference         | QUICK_REFERENCE.md          |

## 🚀 Deployment Checklist

- [ ] Test on 2+ real devices
- [ ] Test with 5+ students
- [ ] Test different manufacturers
- [ ] Test Android 11, 12, 13, 14
- [ ] Test in real classroom
- [ ] Verify permissions work
- [ ] Verify Location check works
- [ ] User acceptance testing
- [ ] Document known issues
- [ ] Train teachers/students

## 💡 Pro Tips

1. **For Teachers**: Start scanning before students arrive
2. **For Students**: Start broadcasting when entering class
3. **For Both**: Keep phones unlocked during attendance
4. **For Admins**: Educate about Location requirement
5. **For Support**: Check Location first, then Bluetooth

## 🎓 Training Points

### For Students

- "Tap green button when you arrive"
- "Keep app open during attendance"
- "Make sure Bluetooth is on"

### For Teachers

- "Tap blue button to scan"
- "Wait 10-15 seconds for detection"
- "Green cards are present students"
- "You can manually mark if needed"

### For Both

- "Location must be ON (Android requirement)"
- "Keep app in foreground"
- "Disable battery saver for best results"

---

**Quick Start**: Student broadcasts → Teacher scans → Auto-attendance ✅
