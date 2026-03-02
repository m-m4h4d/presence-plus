# Bluetooth Attendance System Implementation

## Overview

This attendance system uses Bluetooth Low Energy (BLE) with a two-package
approach:

- **Students (Broadcasters)**: Use `flutter_ble_peripheral` to advertise their
  presence
- **Teachers (Scanners)**: Use `flutter_blue_plus` to detect broadcasting
  students

## Architecture

### UUID Strategy

- Single UUID for entire app: `3e9ad94e-83a5-4006-b2d4-1c3944bed1c7`
- All students broadcast with this UUID
- Teachers filter scans by this UUID for efficiency
- Student identification via device name format: `RollNo:Name`

### Key Components

#### 1. Constants (`lib/constants/bluetooth_constants.dart`)

- Defines the shared UUID
- Device name formatting utilities
- Timeout configurations

#### 2. Student Broadcasting Service (`lib/services/student_broadcast_service.dart`)

- Uses `flutter_ble_peripheral` package
- Advertises student presence with UUID and formatted name
- Handles permissions (Bluetooth Advertise, Connect, Location)

#### 3. Teacher Scanning Service (`lib/services/teacher_scan_service.dart`)

- Uses `flutter_blue_plus` package
- Scans with UUID filter for efficiency
- Auto-restarts scan every 45 seconds to clear Bluetooth cache
- Streams detected students in real-time

#### 4. Student Screen (`lib/screens/mobile/student/student_screen.dart`)

- Simple UI to start/stop broadcasting
- Shows broadcasting status
- Displays student profile info

#### 5. Take Attendance Screen (`lib/screens/mobile/teacher/take_attendance_screen.dart`)

- Scans for broadcasting students
- Auto-marks detected students as present
- Manual override available
- Shows scan statistics

## Critical Requirements for Low-End Devices

### Android Permissions

- **Android 12+**: `BLUETOOTH_SCAN`, `BLUETOOTH_ADVERTISE`, `BLUETOOTH_CONNECT`
- **Android 11-**: `ACCESS_FINE_LOCATION` + GPS must be enabled

### Location Services

- Must be enabled on Android for Bluetooth scanning to work
- App checks and prompts user if disabled

### Battery Optimization

- Keep app in foreground during attendance
- Advise users to disable battery optimization for the app
- Especially important for Xiaomi, Huawei, Samsung devices

### Scan Reliability

- Automatic scan restart every 45 seconds clears Bluetooth cache
- Improves detection on low-end devices
- Prevents stale device list

## Device Name Format

Students broadcast with short device names for compatibility:

```
Format: "RollNo:Name"
Example: "CS001:John"
```

Names are truncated to 8 characters to stay under 15-character limit for older
chipsets.

## Workflow

### Student Side

1. Open app and login
2. Tap "Start Broadcasting"
3. Grant Bluetooth permissions
4. Keep app open and phone nearby
5. Automatically detected by teacher

### Teacher Side

1. Open class for attendance
2. Tap "Start Scanning"
3. Grant Bluetooth and Location permissions
4. Students detected automatically
5. Manual override available
6. Finish and save attendance

## Testing Checklist

- [ ] Student can start broadcasting
- [ ] Teacher can start scanning
- [ ] Teacher detects broadcasting students
- [ ] Auto-marking works correctly
- [ ] Manual marking works
- [ ] Scan auto-restart works (45 sec intervals)
- [ ] Works with Bluetooth off → on
- [ ] Works with Location off → on
- [ ] Multiple students detected simultaneously
- [ ] Works on low-end Android devices

## Troubleshooting

### Student Not Detected

1. Ensure student is broadcasting (green status)
2. Check Bluetooth is enabled on both devices
3. Check Location services enabled (Android)
4. Ensure devices within 10 meters
5. Check battery saver mode is off
6. Restart broadcasting if needed

### Scanning Fails

1. Enable Bluetooth
2. Enable Location services
3. Grant all permissions
4. Restart scan
5. Check for Android manufacturer restrictions

### Poor Detection Range

1. Keep devices closer (< 10 meters)
2. Remove obstacles between devices
3. Avoid interference from other Bluetooth devices
4. Keep app in foreground

## Performance Optimization

- UUID filtering reduces CPU load
- Short device names reduce packet size
- Auto-restart prevents memory buildup
- Foreground operation ensures reliability

## Future Enhancements

- Background scanning support
- Multiple class UUID support
- Enhanced signal strength indicators
- Attendance history sync
- Offline mode support
