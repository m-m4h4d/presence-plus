# Fix Browse Classes Issue - Step by Step Guide

## Problem Summary

Students cannot see classes in the Browse Classes screen. The console shows:

1. **Permission denied** on `students` collection
2. **Missing Firestore index** for the query
3. **0 classes found** even though classes exist

## Root Causes

1. Your old Firestore rules had `student_profiles` but the app uses `students`
   collection
2. Missing composite index for `isEnrollmentOpen` + `createdAt` query
3. Possible data inconsistency in existing classes

---

## STEP 1: Update Firestore Security Rules

### Instructions:

1. Open Firebase Console: https://console.firebase.google.com
2. Select your project: **presence-plus-ef90d**
3. Go to **Firestore Database** → **Rules** tab
4. **REPLACE ALL** existing rules with the updated rules from
   `FIRESTORE_SECURITY_RULES.txt`
5. Click **Publish**

### Key Changes:

- Changed `match /student_profiles/{userId}` → `match /students/{userId}`
- This allows students to read their own profile and browse classes

---

## STEP 2: Create Firestore Index

The error message provides a direct link to create the index. You have two
options:

### Option A: Use the Auto-Generated Link (EASIEST)

1. Look at your console error log
2. Find the line that says:
   `The query requires an index. You can create it here:`
3. Click the URL that follows (it looks like:
   `https://console.firebase.google.com/v1/r/project/presence-plus-ef90d/firestore/indexes?create_composite=...`)
4. This will open Firebase Console with the index pre-configured
5. Click **Create Index**
6. Wait 2-5 minutes for the index to build

### Option B: Create Manually

1. Go to Firebase Console → Firestore Database → **Indexes** tab
2. Click **Create Index**
3. Configure:
   - Collection ID: `classes`
   - Field 1: `isEnrollmentOpen` → Ascending
   - Field 2: `createdAt` → Descending
   - Query scope: Collection
4. Click **Create**
5. Wait 2-5 minutes for the index to build

---

## STEP 3: Fix Existing Classes Data

Your existing classes might not have the `isEnrollmentOpen` field set correctly.

### Instructions:

1. After updating rules and creating the index, **close and reopen your app**
2. Log in as a **student**
3. Go to **Browse Classes** screen
4. If you still see "No classes available", tap the **wrench icon** (🔧) in the
   top-right corner
5. This will run a fix that adds `isEnrollmentOpen: true` to all existing
   classes
6. Wait for the success message
7. Pull down to refresh the list

---

## STEP 4: Verify the Fix

### Test as Teacher:

1. Log in as teacher
2. Go to **Manage Classes**
3. Verify your classes are visible
4. Open a class → Check that enrollment is "Open" (green toggle)

### Test as Student:

1. Log in as student
2. Go to **Browse Classes**
3. You should now see all classes with open enrollment
4. Try enrolling with the enrollment code
5. Check **My Classes** to see enrolled classes

---

## Expected Console Output (After Fix)

```
I/flutter: Fetching open classes from Firestore...
I/flutter: Attempting query with orderBy...
I/flutter: Query without orderBy successful! Found 2 documents
I/flutter: Processing class document: [classId1]
I/flutter: Processing class document: [classId2]
I/flutter: Returning 2 open classes (sorted in memory)
I/flutter: Found 2 open classes
```

---

## Troubleshooting

### Still seeing "Permission Denied"?

- Make sure you published the updated rules in Firebase Console
- Log out and log back in to refresh authentication
- Check that the rules show `students` not `student_profiles`

### Still seeing "Missing Index"?

- Wait 2-5 minutes after creating the index
- Check Firebase Console → Indexes tab to see if it's still building
- The app will automatically fall back to query without orderBy

### Still seeing 0 classes?

- Tap the wrench icon (🔧) in Browse Classes screen
- This fixes the `isEnrollmentOpen` field on existing classes
- Make sure classes have enrollment toggle set to "Open" (teacher side)

### Classes show on teacher side but not student side?

- Check that `isEnrollmentOpen` is set to `true` in Firestore
- Go to Firebase Console → Firestore → classes collection
- Click on a class document and verify `isEnrollmentOpen: true`

---

## Quick Checklist

- [ ] Updated Firestore rules (changed `student_profiles` → `students`)
- [ ] Published the rules in Firebase Console
- [ ] Created composite index for `isEnrollmentOpen` + `createdAt`
- [ ] Waited for index to finish building (2-5 minutes)
- [ ] Closed and reopened the app
- [ ] Ran the fix using wrench icon (if needed)
- [ ] Verified classes show in Browse Classes screen
- [ ] Successfully enrolled in a class using enrollment code

---

## Need More Help?

If you're still having issues after following all steps:

1. Share the complete console output when opening Browse Classes
2. Share a screenshot of your Firestore rules
3. Share a screenshot of your Firestore indexes
4. Share a screenshot of a class document from Firestore
