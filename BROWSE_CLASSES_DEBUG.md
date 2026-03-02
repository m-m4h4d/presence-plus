# Browse Classes Debug Guide

## Issue

Students cannot see available classes on the Browse Classes screen.

## Debugging Steps

### Step 1: Check Console Output

After hot reload, navigate to Browse Classes screen and watch for these
messages:

```
Loading classes for student: [user-id]
Fetching open classes from Firestore...
Attempting query with orderBy...
Query successful! Found X documents
Processing class document: [class-id]
Returning X open classes
Student enrolled in X classes
```

### Step 2: Possible Console Messages

#### Success Case:

```
Found 3 open classes
Open class: Data Structures (abc123) - Enrollment: true
```

#### No Classes Case:

```
Found 0 open classes
```

**Cause**: No classes created OR all classes have `isEnrollmentOpen: false`

#### Index Error Case:

```
Error with orderBy, trying without: [index error]
Query without orderBy successful! Found X documents
```

**Cause**: Missing Firestore composite index

#### Permission Error Case:

```
Error loading classes: [permission-denied]
```

**Cause**: Firestore security rules blocking read access

#### Network Error Case:

```
Error loading classes: [network error]
```

**Cause**: No internet connection or Firebase not reachable

## Common Issues & Solutions

### Issue 1: No Classes Created

**Symptoms**: Console shows "Found 0 open classes"

**Solution**:

1. Login as teacher
2. Create a class
3. Verify enrollment is open (green badge)
4. Note the enrollment code
5. Go back to student and refresh

### Issue 2: Enrollment Closed

**Symptoms**: Classes exist but don't show for students

**Solution**:

1. Login as teacher
2. Open class details
3. Tap 3-dot menu → Toggle enrollment
4. Ensure it says "Enrollment Open"
5. Go back to student and refresh

### Issue 3: Firestore Security Rules

**Symptoms**: Console shows "permission-denied"

**Solution**: Update Firestore rules to allow students to read classes:

```javascript
match /classes/{classId} {
  allow read: if request.auth != null;
  allow create: if request.auth != null && 
    request.auth.uid == request.resource.data.teacherId;
  allow update, delete: if request.auth != null && 
    request.auth.uid == resource.data.teacherId;
}
```

### Issue 4: Missing Composite Index

**Symptoms**: Console shows index error with link

**Solution**:

1. Click the link in console (or check Firebase Console)
2. Create the composite index:
   - Collection: `classes`
   - Fields: `isEnrollmentOpen` (Ascending), `createdAt` (Descending)
3. Wait for index to build (1-2 minutes)
4. Refresh the app

### Issue 5: Network/Firebase Connection

**Symptoms**: Timeout or network errors

**Solution**:

1. Check internet connection
2. Verify Firebase project is active
3. Check Firebase Console for outages
4. Try restarting the app

## Manual Test

### Create Test Class (Teacher):

1. Login as teacher
2. Sidebar → Manage Classes → + button
3. Fill in:
   - Class Name: "Test Class"
   - Course Code: "TEST101"
   - Section: "A"
   - Semester: "Fall 2024"
   - Department: "Testing"
   - Max Students: 50
4. Tap "Create Class"
5. Note the enrollment code (e.g., "ABC123")
6. Verify class appears in list
7. Open class details
8. Verify "Enrollment Open" badge is green

### Verify in Firebase Console:

1. Go to Firebase Console
2. Navigate to Firestore Database
3. Open `classes` collection
4. Find your test class
5. Verify fields:
   - `isEnrollmentOpen: true`
   - `enrollmentCode: "ABC123"`
   - `createdAt: [timestamp]`

### Test Browse Classes (Student):

1. Login as student
2. Sidebar → Browse Classes
3. Watch console for debug messages
4. Should see "Test Class" in the list
5. If not, check console for errors

## Quick Fixes

### Fix 1: Force Refresh

Pull down on the Browse Classes screen to refresh

### Fix 2: Clear App Data

1. Uninstall app
2. Reinstall app
3. Login again
4. Try browsing classes

### Fix 3: Use Enrollment Code

If browsing doesn't work, use the enrollment code:

1. Get code from teacher
2. Enter code in the input field
3. Tap "Join"
4. Should enroll successfully

## Expected Behavior

### When Working Correctly:

1. Student opens Browse Classes
2. Loading indicator shows briefly
3. List of classes appears
4. Each class shows:
   - Class name
   - Course code and section
   - Teacher name
   - Department
   - Semester
   - "Enroll" button (if not enrolled)
   - "ENROLLED" badge (if already enrolled)

### Empty State:

If no classes available:

- Shows icon and message: "No classes available"
- Shows: "Use enrollment code to join a class"

## Verification Checklist

- [ ] Teacher can create classes
- [ ] Classes appear in teacher's "Manage Classes"
- [ ] Class has enrollment code
- [ ] Enrollment is open (green badge)
- [ ] Firebase Console shows class with `isEnrollmentOpen: true`
- [ ] Student can login
- [ ] Browse Classes screen loads
- [ ] Console shows "Fetching open classes..."
- [ ] Console shows "Found X open classes"
- [ ] Classes appear in list
- [ ] Can enroll using "Enroll" button
- [ ] Can enroll using enrollment code

## Still Not Working?

If after all these steps classes still don't show:

1. **Check Firestore Rules**: Ensure students can read classes
2. **Check Network**: Verify internet connection
3. **Check Firebase Project**: Ensure correct project is connected
4. **Check Console**: Look for any error messages
5. **Try Enrollment Code**: Use code as fallback
6. **Contact Support**: Share console logs for debugging

## Console Commands to Run

To get more info, you can add these to the browse classes screen:

```dart
// Check if user is logged in
print('Current user: ${FirebaseAuth.instance.currentUser?.uid}');

// Check Firestore connection
print('Firestore instance: ${FirebaseFirestore.instance}');

// Test simple query
final test = await FirebaseFirestore.instance.collection('classes').limit(1).get();
print('Test query returned ${test.docs.length} documents');
```
