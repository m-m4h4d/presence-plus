# CREATE FIRESTORE INDEX - DO THIS NOW

## The Problem

Your console shows: "The query requires an index"

## The Solution (1 minute)

### STEP 1: Copy This URL

Copy this ENTIRE URL from your console error (it's very long):

```
https://console.firebase.google.com/v1/r/project/presence-plus-ef90d/firestore/indexes?create_composite=ClNwcm9qZWN0cy9wcmVzZW5jZS1wbHVzLWVmOTBkL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9jbGFzc2VzL2luZGV4ZXMvXxABGhQKEGlzRW5yb2xsbWVudE9wZW4QARoNCgljcmVhdGVkQXQQAhoMCghfX25hbWVfXxAC
```

### STEP 2: Open in Browser

1. Paste the URL in your browser
2. It will open Firebase Console with the index pre-configured

### STEP 3: Create Index

1. Click the **"Create Index"** button
2. Wait 2-5 minutes for it to build
3. You'll see "Building..." then "Enabled"

---

## After Creating the Index

1. **Close your app completely**
2. **Reopen the app**
3. Log in as student
4. Go to Browse Classes
5. Tap the **bug icon** (🐛) in top-right to run diagnostic
6. Check the console output

---

## What the Diagnostic Will Show

The bug icon will check:

- How many classes exist in Firestore
- Which classes have `isEnrollmentOpen: true`
- The data type of `isEnrollmentOpen` field

This will tell us if:

- Classes exist but don't have the field
- Classes exist but field is wrong type (string vs boolean)
- Classes don't exist at all

---

## Next Steps Based on Diagnostic

### If diagnostic shows "0 total classes":

- Classes were not created properly
- Log in as teacher and create a new class
- Make sure enrollment is toggled ON (green)

### If diagnostic shows "X total classes, 0 open":

- Classes exist but `isEnrollmentOpen` is not set correctly
- Tap the **wrench icon** (🔧) to fix them
- Or toggle enrollment OFF then ON in teacher's class details

### If diagnostic shows "X total classes, X open":

- Classes are configured correctly
- The issue is the missing index
- Wait for index to finish building (check Firebase Console → Indexes)

---

## Quick Checklist

- [ ] Created the Firestore index using the URL
- [ ] Waited 2-5 minutes for index to build
- [ ] Verified index shows "Enabled" in Firebase Console
- [ ] Closed and reopened the app
- [ ] Ran diagnostic (bug icon)
- [ ] Checked console output
- [ ] If needed, ran fix (wrench icon)
