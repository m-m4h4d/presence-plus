# QUICK FIX - Browse Classes Not Working

## The Problem

Students cannot see classes or enroll because of **Firestore permission
errors**.

Your old rules had `student_profiles` but the app uses `students` collection.

---

## THE FIX (3 Simple Steps)

### STEP 1: Update Firestore Rules (2 minutes)

1. Open: https://console.firebase.google.com
2. Select project: **presence-plus-ef90d**
3. Go to: **Firestore Database** → **Rules** tab
4. **DELETE ALL** existing rules
5. **COPY** the rules from `FIRESTORE_SECURITY_RULES.txt` file
6. **PASTE** into Firebase Console
7. Click **Publish** button
8. Wait for "Rules published successfully" message

### STEP 2: Create Missing Index (1 minute)

You'll see an error in your console with a link like:

```
https://console.firebase.google.com/v1/r/project/presence-plus-ef90d/firestore/indexes?create_composite=...
```

1. **COPY** that entire URL from your console
2. **PASTE** it in your browser
3. Click **Create Index** button
4. Wait 2-5 minutes for it to build (you'll see "Building..." status)

### STEP 3: Test the Fix

1. **Close** your app completely
2. **Reopen** the app
3. Log in as **student**
4. Go to **Browse Classes**
5. You should now see your classes!

---

## If You Still Don't See Classes

After completing steps 1-3, if classes still don't show:

1. In Browse Classes screen, tap the **wrench icon** (🔧) in top-right
2. Wait for "Classes fixed!" message
3. Pull down to refresh

This fixes any existing classes that don't have the `isEnrollmentOpen` field.

---

## How to Verify It's Working

### Console Output Should Show:

```
I/flutter: Fetching open classes from Firestore...
I/flutter: Query without orderBy successful! Found 2 documents
I/flutter: Returning 2 open classes
```

### NOT This:

```
W/Firestore: PERMISSION_DENIED
I/flutter: Found 0 documents
```

---

## Enrollment Code Should Work

After fixing the rules:

1. Enter the 6-character code (e.g., ABC123)
2. Click **Join**
3. Should see: "Successfully enrolled in class!"
4. Class appears in **My Classes**

---

## Still Having Issues?

Check these:

1. **Rules published?** Go to Firebase Console → Rules tab → Should see your new
   rules
2. **Index built?** Go to Firebase Console → Indexes tab → Should show "Enabled"
   (not "Building")
3. **Logged in?** Make sure you're logged in as a student
4. **Classes exist?** Log in as teacher and verify classes are created with
   enrollment open

---

## Need the Rules Again?

They're in the file: `FIRESTORE_SECURITY_RULES.txt`

Just copy everything from that file and paste into Firebase Console → Firestore
→ Rules.
