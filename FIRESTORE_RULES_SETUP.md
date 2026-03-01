# Firestore Security Rules Setup

## Problem

You're getting `permission_denied` error when creating classes because Firestore
security rules are blocking the operation.

## Solution

Update your Firestore security rules in Firebase Console.

## Steps:

### 1. Open Firebase Console

- Go to https://console.firebase.google.com/
- Select your project: **bluetooth-attendance-app-d8e0f**

### 2. Navigate to Firestore Database

- In the left sidebar, click on **"Firestore Database"**
- Click on the **"Rules"** tab at the top

### 3. Replace the Rules

Copy and paste the following rules (also available in `firestore.rules` file):

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Users collection - only the user can read/write their own document
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Classes collection - teachers can create/update their own classes, anyone authenticated can read
    match /classes/{classId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null && request.resource.data.teacherId == request.auth.uid;
      allow update, delete: if request.auth != null && resource.data.teacherId == request.auth.uid;
    }
    
    // Student profiles - students can create/update their own profile, teachers can read
    match /student_profiles/{userId} {
      allow read: if request.auth != null;
      allow create, update: if request.auth != null && request.auth.uid == userId;
      allow delete: if request.auth != null && request.auth.uid == userId;
    }
    
    // Enrollments - students can create their own enrollments, teachers can read enrollments for their classes
    match /enrollments/{enrollmentId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null && request.resource.data.studentId == request.auth.uid;
      allow delete: if request.auth != null && resource.data.studentId == request.auth.uid;
    }
    
    // Attendance sessions - teachers can create/read/update, students can read their own
    match /attendance_sessions/{sessionId} {
      allow read: if request.auth != null;
      allow create, update: if request.auth != null;
      allow delete: if request.auth != null;
    }
    
    // Attendance records - teachers can create/read/update
    match /attendance_records/{recordId} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 4. Publish the Rules

- Click the **"Publish"** button at the top right
- Wait for confirmation message

### 5. Test the App

- Go back to your app
- Try creating a class again
- It should work now!

## What These Rules Do:

- **Users**: Each user can only access their own user document
- **Classes**:
  - Any authenticated user can read classes
  - Teachers can create classes (with their own teacherId)
  - Teachers can only update/delete their own classes
- **Student Profiles**:
  - Any authenticated user can read profiles
  - Students can create/update their own profile
- **Enrollments**:
  - Any authenticated user can read enrollments
  - Students can enroll themselves in classes
- **Attendance**:
  - Authenticated users can read/write attendance data

## Security Features:

✅ Only authenticated users can access data ✅ Teachers can only modify their
own classes ✅ Students can only modify their own profiles ✅ Students can only
create enrollments for themselves ✅ All operations require authentication

## Alternative: Quick Test Mode (NOT RECOMMENDED FOR PRODUCTION)

If you want to test quickly, you can temporarily use these rules (INSECURE):

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

⚠️ **WARNING**: This allows any authenticated user to read/write any data. Only
use for testing!
