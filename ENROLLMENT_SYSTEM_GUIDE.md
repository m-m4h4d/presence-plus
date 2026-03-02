# Class Enrollment System Guide

## Overview

The app has a complete enrollment system where students can self-enroll in
classes and teachers can see all enrolled students automatically.

## How It Works

### For Teachers

1. **Create a Class**
   - Navigate to "Manage Classes" from sidebar
   - Tap the "+" button to create a new class
   - Fill in class details (name, course code, section, semester, department)
   - System automatically generates a unique 6-character enrollment code
   - Class is created with enrollment open by default

2. **View Enrollment Code**
   - Open any class from "Manage Classes"
   - The enrollment code is displayed prominently at the top
   - Share this code with students

3. **View Enrolled Students**
   - Open any class from "Manage Classes"
   - All enrolled students are listed automatically
   - Shows student name and roll number
   - Updates in real-time when students enroll
   - Pull down to refresh the list

4. **Manage Enrollment**
   - Toggle enrollment open/closed from class details menu
   - Remove students if needed
   - Manually add students who haven't registered yet

### For Students

1. **Enroll Using Code**
   - Navigate to "Browse Classes" from sidebar
   - Enter the 6-character enrollment code provided by teacher
   - Tap "Join" button
   - Automatically enrolled in the class

2. **Browse Available Classes**
   - View all classes with open enrollment
   - See class details (teacher, department, semester)
   - Tap "Enroll" button to join directly
   - Already enrolled classes show "ENROLLED" badge

3. **View My Classes**
   - Navigate to "My Classes" from sidebar
   - See all classes you're enrolled in
   - Access class details and attendance history

## Database Structure

### Collections

1. **classes**
   - Stores class information
   - Fields: className, courseCode, section, semester, department,
     enrollmentCode, teacherId, etc.

2. **enrollments**
   - Links students to classes
   - Fields: classId, studentId, studentName, studentEmail, rollNumber, status,
     enrolledAt

3. **students**
   - Student profile information
   - Fields: userId, name, email, rollNumber, department, etc.

## Enrollment Flow

```
Student enters code → System finds class → Checks if enrollment open → 
Checks if already enrolled → Checks class capacity → Creates enrollment record → 
Teacher sees student in class details
```

## Features

### Automatic Updates

- Teachers see students immediately after they enroll
- Students see "ENROLLED" badge on classes they've joined
- Real-time enrollment count updates

### Validation

- Prevents duplicate enrollments
- Checks class capacity limits
- Validates enrollment codes
- Checks if enrollment is open

### Error Handling

- Clear error messages for invalid codes
- Alerts when class is full
- Notifications for already enrolled students

## Debugging

All enrollment operations now have detailed console logging:

1. **Class Creation**
   - Logs teacher ID and class details
   - Shows generated enrollment code
   - Displays class ID on success

2. **Student Enrollment**
   - Logs enrollment code and student details
   - Shows class found and enrollment status
   - Displays enrollment ID on success

3. **Loading Students**
   - Logs class ID being queried
   - Shows number of enrollments found
   - Lists each student loaded

## Firestore Security Rules

Make sure your Firestore rules allow:

```javascript
// Allow teachers to create classes
match /classes/{classId} {
  allow read: if request.auth != null;
  allow create: if request.auth != null && request.auth.uid == request.resource.data.teacherId;
  allow update, delete: if request.auth != null && request.auth.uid == resource.data.teacherId;
}

// Allow students to enroll
match /enrollments/{enrollmentId} {
  allow read: if request.auth != null;
  allow create: if request.auth != null && request.auth.uid == request.resource.data.studentId;
  allow delete: if request.auth != null && 
    (request.auth.uid == resource.data.studentId || 
     get(/databases/$(database)/documents/classes/$(resource.data.classId)).data.teacherId == request.auth.uid);
}

// Allow reading student profiles
match /students/{studentId} {
  allow read: if request.auth != null;
  allow write: if request.auth != null && request.auth.uid == studentId;
}
```

## Composite Indexes Required

Firestore will prompt you to create these indexes when first used:

1. **classes collection**
   - teacherId (Ascending) + createdAt (Descending)
   - isEnrollmentOpen (Ascending) + createdAt (Descending)

2. **enrollments collection**
   - classId (Ascending) + status (Ascending)
   - studentId (Ascending) + status (Ascending)

The app now has fallback logic to work without these indexes (sorts in memory),
but indexes improve performance.

## Testing the System

1. **Create a class as teacher**
   - Watch console for "Class created successfully with ID: xxx"
   - Note the enrollment code displayed

2. **Enroll as student**
   - Use the enrollment code
   - Watch console for "Successfully enrolled in class"
   - Check "My Classes" to see the class

3. **Verify as teacher**
   - Open the class details
   - Pull down to refresh
   - Student should appear in the list
   - Watch console for "Loaded X students"

## Troubleshooting

### Students not appearing for teacher

1. Check console logs for errors
2. Verify student profile exists in Firestore
3. Check enrollment status is "approved"
4. Pull down to refresh the list
5. Verify Firestore security rules

### Enrollment code not working

1. Check code is exactly 6 characters
2. Verify enrollment is open for the class
3. Check console for "Invalid enrollment code" or other errors
4. Verify class exists in Firestore

### Already enrolled error

1. Check "My Classes" to confirm enrollment
2. Verify enrollment record exists in Firestore
3. Try refreshing the browse classes screen
