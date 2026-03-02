# Where to Take Attendance - Visual Guide

## 🎯 Three Ways to Take Attendance

### Method 1: From Class Details (Recommended)

```
1. Open app as Teacher
2. Tap hamburger menu (☰) → "Manage Classes"
3. Tap on any class card
4. Scroll to bottom
5. Tap "Take Attendance" button (green button at bottom)
```

**Button Status:**

- ✅ Green button: "Take Attendance" - Ready to scan
- ⚠️ Grey button: "Add Students First" - No students enrolled yet

### Method 2: From Manage Classes (Quick Access)

```
1. Open app as Teacher
2. Tap hamburger menu (☰) → "Manage Classes"
3. Tap the 3-dot menu (⋮) on any class card
4. Select "Take Attendance"
```

**Note:** If no students enrolled, you'll see a message: "No students enrolled
yet. Add students first."

### Method 3: From Teacher Dashboard

```
1. Open app as Teacher
2. Tap "Take Attendance" card
3. Select a class from the list
```

## 📱 Screen Flow

### Teacher Flow

```
Login as Teacher
    ↓
Dashboard
    ↓
Manage Classes (from sidebar ☰)
    ↓
Select a Class
    ↓
Class Details Screen
    ↓
[Take Attendance] Button (at bottom)
    ↓
Take Attendance Screen
    ↓
[Start Scanning (BLE)] Button
    ↓
Students detected automatically
    ↓
[Finish Attendance] Button
    ↓
Attendance Summary
```

### Student Flow

```
Login as Student
    ↓
Dashboard
    ↓
Mark Attendance (from sidebar ☰)
    ↓
Student Broadcast Screen
    ↓
[Start Broadcasting] Button
    ↓
Keep app open
    ↓
Wait for teacher to scan
    ↓
[Stop Broadcasting] Button
```

## 🔍 What You Should See

### Class Details Screen (Teacher)

```
┌─────────────────────────────────┐
│ ← Class Name              ⋮     │
├─────────────────────────────────┤
│                                 │
│  [Class Info Card]              │
│  Course Code: CS101             │
│  Section: A                     │
│  Enrollment Code: ABC123        │
│                                 │
│  [Stats]                        │
│  Enrolled: 5    Capacity: 100   │
│                                 │
│  Enrolled Students              │
│  ┌─────────────────────────┐   │
│  │ 👤 John Doe             │   │
│  │    Roll No: CS001       │   │
│  └─────────────────────────┘   │
│  ┌─────────────────────────┐   │
│  │ 👤 Jane Smith           │   │
│  │    Roll No: CS002       │   │
│  └─────────────────────────┘   │
│                                 │
├─────────────────────────────────┤
│  [Take Attendance] 🔍          │  ← THIS BUTTON!
└─────────────────────────────────┘
```

### Take Attendance Screen (Teacher)

```
┌─────────────────────────────────┐
│ ← Take Attendance          ?    │
├─────────────────────────────────┤
│                                 │
│  [Stats Card]                   │
│  Total: 5  Present: 0  Absent: 5│
│                                 │
│  [Start Scanning (BLE)] 🔍     │  ← SCAN BUTTON!
│                                 │
│  Student List:                  │
│  ┌─────────────────────────┐   │
│  │ 👤 John Doe      ✓      │   │
│  │    Roll No: CS001       │   │
│  └─────────────────────────┘   │
│  ┌─────────────────────────┐   │
│  │ 👤 Jane Smith    ✓      │   │
│  │    Roll No: CS002       │   │
│  └─────────────────────────┘   │
│                                 │
├─────────────────────────────────┤
│  [Finish Attendance] ✓         │
└─────────────────────────────────┘
```

### Student Broadcast Screen

```
┌─────────────────────────────────┐
│ ← Mark Attendance               │
├─────────────────────────────────┤
│                                 │
│  [Profile Card]                 │
│  Your Profile                   │
│  John Doe                       │
│  Roll No: CS001                 │
│                                 │
│  [Status Card]                  │
│  🔵 Broadcasting Active         │
│  Your attendance is being       │
│  broadcast                      │
│                                 │
│  [Start Broadcasting] 📡       │  ← START BUTTON!
│                                 │
│  How it works:                  │
│  1. Tap "Start Broadcasting"    │
│  2. Keep this screen open       │
│  3. Wait for teacher to scan    │
│  4. Attendance marked auto      │
│                                 │
└─────────────────────────────────┘
```

## ⚠️ Common Issues

### "I don't see the Take Attendance button"

**Cause:** You might be on the wrong screen

**Solution:**

1. Make sure you're logged in as Teacher
2. Go to "Manage Classes" from sidebar (☰)
3. Tap on a class card (not the menu)
4. Scroll to the bottom
5. Button should be there (green or grey)

### "Button is grey and says 'Add Students First'"

**Cause:** No students enrolled in the class yet

**Solution:**

1. Share enrollment code with students
2. Students enroll using the code
3. Pull down to refresh the class details
4. Button will turn green

### "I see the button but nothing happens when I tap it"

**Cause:** App might be loading or no students enrolled

**Solution:**

1. Wait for loading to finish
2. Check if students are enrolled
3. Pull down to refresh
4. Try again

## 📝 Quick Checklist

Before taking attendance, ensure:

- ✅ Class is created
- ✅ Students are enrolled (at least 1)
- ✅ You're on the Class Details screen
- ✅ You can see the "Take Attendance" button at bottom
- ✅ Button is green (not grey)

## 🎓 First Time Setup

If this is your first time:

1. **Create a class**:
   - Sidebar (☰) → Manage Classes → + button
   - Fill in details
   - Note the enrollment code

2. **Add students**:
   - Share enrollment code with students
   - Students use "Browse Classes" to enroll
   - OR manually add students from class details

3. **Take attendance**:
   - Open class → Scroll down → "Take Attendance"
   - Tap "Start Scanning (BLE)"
   - Students start broadcasting
   - Wait 30-60 seconds
   - Tap "Finish Attendance"

## 🚀 You're Ready!

The buttons are now visible and ready to use. Just follow the flow above and
you'll be taking attendance in no time!

**Need more help?** Check:

- `QUICK_START_ATTENDANCE.md` - Quick reference
- `BLE_ATTENDANCE_GUIDE.md` - Detailed documentation
