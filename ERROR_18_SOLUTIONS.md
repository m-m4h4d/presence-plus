# Error 18 (UNDOCUMENTED) - Solutions

## What is Error 18?

Error 18 is an Android BLE advertising error that means:

- Advertising packet configuration rejected by hardware
- Device may not support BLE peripheral mode properly
- Previous advertising session not fully cleaned up
- Device-specific firmware limitation

## Your Device Issue

Your device (appears to be OPPO based on logs) is rejecting ALL advertising
attempts, even the simplest ones (no UUID + 4 characters).

This suggests a **device-specific limitation** rather than a packet size issue.

## Immediate Solutions

### Solution 1: Restart Bluetooth (RECOMMENDED - TRY FIRST)

1. Turn OFF Bluetooth completely
2. Wait 5 seconds
3. Turn ON Bluetooth
4. Try broadcasting again

This clears any stuck advertising sessions.

### Solution 2: Restart Device

1. Restart your phone completely
2. Open app
3. Try broadcasting again

This ensures complete Bluetooth stack reset.

### Solution 3: Clear App Data

1. Go to Settings > Apps > [Your App]
2. Tap "Storage"
3. Tap "Clear Data"
4. Reopen app and login
5. Try broadcasting again

### Solution 4: Test on Different Device

Some devices (especially budget OPPO/Realme models) have limited BLE peripheral
support.

**Devices known to work well:**

- Nokia (most models)
- Samsung Galaxy series
- Google Pixel
- OnePlus
- Xiaomi (most models)

**Devices with known issues:**

- Some OPPO A-series
- Some Realme budget models
- Very old devices (Android < 8)

## Alternative Approach: QR Code Attendance

If BLE continues to fail, we can implement a QR code-based system:

### How it works:

1. Teacher generates a unique QR code for the session
2. Students scan the QR code with their camera
3. App marks them present
4. QR code expires after class time

### Advantages:

- Works on ALL devices
- No Bluetooth required
- No permissions needed
- Faster marking

### Disadvantages:

- Students can share QR code (less secure)
- Requires camera access
- Not automatic (students must scan)

Would you like me to implement the QR code system as a backup?

## Technical Details

### What We Tried:

1. ✅ UUID + Device Name - Failed (Error 18)
2. ✅ UUID + 4-char Roll Number - Failed (Error 18)
3. ✅ No UUID + Device Name - Failed (Error 18)
4. ✅ No UUID + 4-char Roll Number - Failed (Error 18)

All attempts failed, suggesting device limitation.

### Error 18 Causes:

- Hardware doesn't support advertising
- Firmware bug in BLE stack
- Previous session not cleaned up
- Android version incompatibility
- Manufacturer disabled BLE peripheral mode

## Next Steps

1. **Try Solution 1** (Restart Bluetooth) - Most likely to work
2. **Try Solution 2** (Restart Device) - If Solution 1 fails
3. **Test on Nokia device** - To verify app works
4. **Consider QR Code backup** - If BLE doesn't work on your devices

## Testing Checklist

- [ ] Restarted Bluetooth
- [ ] Restarted device
- [ ] Cleared app data
- [ ] Tested on different device
- [ ] Verified Android version (need 5.0+)
- [ ] Checked if device supports BLE peripheral mode

## Device Compatibility Check

To check if your device supports BLE peripheral mode:

1. Install "BLE Peripheral" app from Play Store
2. Try to start advertising
3. If it fails with Error 18, your device doesn't support it

## Recommendation

Since you have both Nokia and OPPO:

- **Nokia**: Use as student device (broadcasting)
- **OPPO**: Use as teacher device (scanning)

Scanning is more widely supported than broadcasting!
