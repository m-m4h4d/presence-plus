# Quick Start: Taking Attendance with Bluetooth

## 🎯 Quick Setup (Do Once)

### All Users

1. Enable Bluetooth in phone settings
2. Enable Location/GPS (Android 11 and below)
3. Grant all app permissions when prompted
4. Disable battery optimization:
   - Settings → Apps → Presence+ → Battery → Unrestricted

## 👨‍🎓 For Students (3 Steps)

### Step 1: Enroll in Class

```
Open app → Browse Classes → Enter code → Join
```

### Step 2: Start Broadcasting

```
Open app → Mark Attendance → Start Broadcasting
```

✅ Keep app open on screen ✅ Stay within 10 meters of teacher

### Step 3: Stop When Done

```
Tap "Stop Broadcasting"
```

## 👨‍🏫 For Teachers (4 Steps)

### Step 1: Create Class

```
Open app → Manage Classes → + button → Fill details
```

📝 Share enrollment code with students

### Step 2: Open Class

```
Manage Classes → Select your class
```

### Step 3: Take Attendance

```
Tap "Take Attendance" → Start Scanning (BLE)
```

⏱️ Wait 30-60 seconds for all students ✅ Students marked automatically

### Step 4: Finish

```
Tap "Finish Attendance" → Confirm
```

📊 View summary and export CSV

## 🔧 Troubleshooting

### Student: Broadcasting Not Working

- ✅ Check Bluetooth is ON
- ✅ Grant all permissions
- ✅ Keep app in foreground
- ✅ Roll number should be < 7 characters

### Teacher: Not Detecting Students

- ✅ Check Bluetooth is ON
- ✅ Enable Location/GPS (Android 11 and below)
- ✅ Grant all permissions
- ✅ Students must be broadcasting
- ✅ Students must be within 10 meters
- ✅ Keep app in foreground

### Still Not Working?

1. Restart Bluetooth
2. Restart app
3. Check console logs
4. Use manual marking as backup

## 📱 Console Logs

### Student Success

```
✅ BLE advertising started successfully
Broadcasting Roll Number: CS001
```

### Teacher Success

```
✅ BLE scan started successfully
✅ Student detected: Roll No: CS001
```

## ⚡ Pro Tips

### For Best Results

1. 📱 Keep app in foreground (don't minimize)
2. 🔋 Disable battery optimization
3. 📍 Enable Location/GPS (Android 11 and below)
4. 📶 Stay within 10 meters
5. ⏱️ Wait 30-60 seconds for detection
6. 🔄 Pull down to refresh if needed

### Battery Saving

- Only broadcast/scan during class time
- Stop when done
- Expected usage: 2-3% per hour

## 🎓 Typical Class Flow

```
Before Class:
├─ Teacher: Create class, share code
└─ Students: Enroll using code

During Class:
├─ Students: Start broadcasting (keep app open)
├─ Teacher: Start scanning
├─ Wait 30-60 seconds
├─ Auto-detection happens
└─ Teacher: Finish attendance

After Class:
├─ Students: Stop broadcasting
├─ Teacher: View summary
└─ Teacher: Export CSV (optional)
```

## 📊 What Gets Recorded

For each student:

- ✅ Name and roll number
- ✅ Present/Absent status
- ✅ Marking method (Auto/Manual)
- ✅ Timestamp
- ✅ Signal strength (RSSI)

## 🚀 Ready to Go!

The system is fully implemented and ready to use. Just follow the steps above
and you're good to go!

**Need help?** Check `BLE_ATTENDANCE_GUIDE.md` for detailed documentation.
