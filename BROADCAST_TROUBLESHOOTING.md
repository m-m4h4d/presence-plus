# Student Broadcasting Troubleshooting Guide

## Issue: Student Cannot Start Broadcasting

### Possible Causes

1. **Build Cache Issue** (Most Common)
   - Old code still running despite file changes
   - Solution: Complete rebuild required

2. **Permissions Not Granted**
   - Bluetooth permissions denied
   - Location permissions denied
   - Solution: Check app permissions in device settings

3. **Device Not Supported**
   - Some devices don't support BLE peripheral mode
   - Solution: Test on different device

4. **Bluetooth Disabled**
   - Bluetooth is turned off
   - Solution: Enable Bluetooth in device settings

## Step-by-Step Fix

### Step 1: Complete Clean Rebuild

Run these commands in order:

```bash
# Stop any running app
flutter clean

# Delete build folder manually
rm -rf build
# OR on Windows:
rmdir /s /q build

# Get dependencies
flutter pub get

# Rebuild and run
flutter run
```

### Step 2: Check Permissions

On the device:

1. Go to Settings > Apps > [Your App Name]
2. Go to Permissions
3. Enable:
   - Bluetooth
   - Location (required for BLE on Android)
   - Nearby devices (Android 12+)

### Step 3: Check Bluetooth

1. Enable Bluetooth in device settings
2. Make sure Bluetooth is not connected to other devices
3. Restart Bluetooth if needed

### Step 4: Test Broadcasting

1. Open app as student
2. Go to "Mark Attendance" or "Broadcast Attendance"
3. Tap "Start Broadcasting"
4. Check console output for errors

## Expected Console Output (Success)

```
=== STARTING BROADCAST ===
Student: [Name]
Roll Number: [Roll Number]
Requesting permissions...
✅ Permissions granted
Checking device support...
✅ Device supports BLE advertising
Starting broadcast...
Starting BLE advertising...
Original Roll Number: 405409
Truncated Device Name: 5409 (last 4 digits)
Packet size: Flags(3) + Name(6) + TxPower(3) = ~12 bytes (no UUID)
✅ BLE advertising started successfully
Broadcasting Roll Number: 5409
```

## Common Error Messages

### Error: "Invalid UUID string: FF01"

**Cause**: Old code still running with 16-bit UUID **Solution**: Complete
rebuild (Step 1)

### Error: "Error 18" or "UNDOCUMENTED"

**Cause**: Advertising packet too large **Solution**:

- Verify latest code is running (no UUID in broadcast)
- Roll number should be truncated to 4 digits
- Complete rebuild

### Error: "Permissions denied"

**Cause**: Bluetooth/Location permissions not granted **Solution**: Grant
permissions in device settings (Step 2)

### Error: "Device does not support BLE advertising"

**Cause**: Device hardware limitation **Solution**: Test on different device
(Nokia, Samsung usually work)

## Verification Checklist

- [ ] Ran `flutter clean`
- [ ] Deleted build folder manually
- [ ] Ran `flutter pub get`
- [ ] Rebuilt app with `flutter run`
- [ ] Uninstalled old app from device
- [ ] Installed fresh build
- [ ] Granted all permissions
- [ ] Enabled Bluetooth
- [ ] Enabled Location services
- [ ] Tested broadcasting
- [ ] Checked console output

## Current Implementation (Correct)

### Broadcast Service

- NO UUID in advertising packet
- Only broadcasts truncated roll number (last 4 digits)
- Packet size: ~12 bytes
- Format: Flags + LocalName + TxPower

### Constants

- UUID defined but NOT used in broadcasting
- Only used by teacher for scanning (optional)
- formatDeviceName() returns last 4 digits of roll number

## If Still Not Working

1. **Check Device Compatibility**
   - Some devices (especially older ones) don't support BLE peripheral mode
   - Test on Nokia, Samsung, or Google Pixel devices

2. **Check Android Version**
   - Android 5.0+ required for BLE peripheral
   - Android 12+ has stricter permissions

3. **Provide Console Output**
   - Copy full console output when starting broadcast
   - Look for specific error messages
   - Share error details for further debugging

## Contact Information

If issue persists after following all steps:

1. Provide device model and Android version
2. Provide full console output
3. Provide exact error message shown to user
4. Confirm all steps in checklist completed
