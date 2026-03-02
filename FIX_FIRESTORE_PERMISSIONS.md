# Fix Firestore Permissions - Step by Step

## 🚨 The Problem

You're seeing this error:

```
[cloud_firestore/permission-denied] The caller does not have permission to execute the specified operation.
```

This means Firestore security rules are blocking students from:

- Reading classes
- Creating enrollments

## ✅ The Solution

Update your Firestore security rules to allow authenticated users to read
classes and create enrollments.

## 📝 Step-by-Step Instructions

### Step 1: Open Firebase Console

1. Go to https://console.firebase.google.com
2. Select your project: **presence-plus-ef90d**
3. Click on **Firestore Database** in the left sidebar

### Step 2: Navigate to Rules

1. Click on the **Rules** tab at the top
2. You'll see the current security rules

### Step 3: Replace Rules

1. **Delete all existing rules**
2. **Copy the rules from `FIRESTORE_SECURITY_RULES.txt`**
3. **Paste into the Firebase Console**

### Step 4: Publish Rules

1. Click the **Publish** button
2. Wait for confirmation message
3. Rules are now active!

## 📋 The Rules Explained

### Classes Collection

```javascript
match /classes/{classId} {
  allow read: if request.auth != null;  // ✅ Anyone logged in can read
  allow create: if request.auth != null && 
    request.auth.uid == request.resource.data.teacherId;  // ✅ Only teacher can create
  allow update, delete: if request.auth != null && 
    request.auth.uid == resource.data.teacherId;  // ✅ Only teacher can modify
}
```

**What this does:**

- ✅ Students can browse/read all classes
- ✅ Teachers can create their own classes
- ✅ Teachers can only modify/delete their own classes

### Enrollments Collection

```javascript
match /enrollments/{enrollmentId} {
  allow read: if request.auth != null;  // ✅ Anyone logged in can read
  allow create: if request.auth != null && 
    request.auth.uid == request.resource.data.studentId;  // ✅ Students can enroll themselves
  allow update, delete: if request.auth != null && (
    request.auth.uid == resource.data.studentId ||  // ✅ Student can modify their enrollment
    get(/databases/$(database)/documents/classes/$(resource.data.classId)).data.teacherId == request.auth.uid  // ✅ Teacher can modify
  );
}
```

**What this does:**

- ✅ Students can enroll themselves in classes
- ✅ Students can see their enrollments
- ✅ Teachers can manage enrollments for their classes

## 🎯 After Updating Rules

### Test 1: Browse Classes (Student)

1. Open app as student
2. Navigate to Browse Classes
3. Should see available classes ✅
4. No permission error ✅

### Test 2: Enroll with Code (Student)

1. Enter enrollment code: `UNDMCY`
2. Tap "Join"
3. Should enroll successfully ✅
4. No permission error ✅

### Test 3: Create Class (Teacher)

1. Open app as teacher
2. Create a new class
3. Should create successfully ✅
4. Class appears in list ✅

## 🔍 Verify Rules Are Active

### Check in Firebase Console:

1. Go to Firestore Database → Rules
2. Look for "Last published" timestamp
3. Should show recent time (just now)

### Check in App:

1. Close and reopen the app
2. Try browsing classes again
3. Should work without errors

## ⚠️ Common Issues

### Issue 1: Rules Not Publishing

**Symptoms**: Still getting permission errors after updating

**Solution**:

1. Wait 1-2 minutes for rules to propagate
2. Close and reopen the app
3. Try again

### Issue 2: Syntax Error in Rules

**Symptoms**: Firebase Console shows error when publishing

**Solution**:

1. Copy the rules exactly from `FIRESTORE_SECURITY_RULES.txt`
2. Don't modify the rules
3. Make sure all brackets match

### Issue 3: Still Getting Errors

**Symptoms**: Permission errors persist

**Solution**:

1. Check you're using the correct Firebase project
2. Verify rules were published (check timestamp)
3. Restart the app completely
4. Check console for specific error messages

## 📱 Quick Test Commands

After updating rules, test these operations:

### As Student:

```
1. Browse Classes → Should show classes
2. Enter code "UNDMCY" → Should enroll
3. View My Classes → Should show enrolled class
```

### As Teacher:

```
1. Create Class → Should succeed
2. View Class Details → Should show students
3. Take Attendance → Should work
```

## 🎉 Success Indicators

You'll know it's working when:

- ✅ No red error messages at bottom of screen
- ✅ Classes appear in Browse Classes screen
- ✅ Can enroll using enrollment code
- ✅ Console shows "Successfully enrolled in class"
- ✅ Enrolled class appears in My Classes

## 🆘 Still Not Working?

If after updating rules you still have issues:

1. **Check Firebase Project**: Ensure you're in the correct project
2. **Check Internet**: Verify internet connection
3. **Check Console**: Look for specific error messages
4. **Restart App**: Close completely and reopen
5. **Clear Cache**: Uninstall and reinstall app

## 📞 Need Help?

Share these details:

1. Screenshot of Firebase Console → Rules tab
2. Console output when trying to browse classes
3. Console output when trying to enroll
4. Timestamp of when you published rules
