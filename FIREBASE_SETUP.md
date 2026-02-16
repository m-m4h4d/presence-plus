# Firebase Setup Instructions - COMPLETE GUIDE

## ✅ Code is Ready! Now Configure Firebase

All the authentication code is implemented and working. You just need to connect
it to Firebase.

---

## 🔥 Step-by-Step Firebase Configuration

### Step 1: Create Firebase Project (5 minutes)

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click **"Add project"** or **"Create a project"**
3. Enter project name: **"Presence Plus"** (or any name)
4. **Disable** Google Analytics (not needed for this app)
5. Click **"Create project"**
6. Wait for project creation, then click **"Continue"**

---

### Step 2: Add Android App to Firebase (10 minutes)

1. In Firebase Console, click the **Android icon** (⚙️ Settings > Project
   settings)
2. Scroll down and click **"Add app"** → Select **Android**
3. Enter these details:
   - **Android package name**: `com.example.bluetooth_attendance`
   - **App nickname**: Presence Plus (optional)
   - **Debug signing certificate**: Leave empty (optional)
4. Click **"Register app"**
5. **Download** the `google-services.json` file
6. **IMPORTANT**: Place the file here:
   ```
   android/app/google-services.json
   ```
7. Click **"Next"** → **"Next"** → **"Continue to console"**

---

### Step 3: Enable Email/Password Authentication (2 minutes)

1. In Firebase Console, go to **"Authentication"** (left sidebar)
2. Click **"Get started"**
3. Go to **"Sign-in method"** tab
4. Click on **"Email/Password"**
5. **Enable** the first toggle (Email/Password)
6. Click **"Save"**

---

### Step 4: Create Firestore Database (3 minutes)

1. In Firebase Console, go to **"Firestore Database"** (left sidebar)
2. Click **"Create database"**
3. Select **"Start in test mode"** (for development)
4. Choose a location close to you (e.g., us-central, asia-south1)
5. Click **"Enable"**

---

### Step 5: Set Firestore Security Rules (2 minutes)

1. In Firestore Database, go to **"Rules"** tab
2. **Replace** all the text with this:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users collection - stores user profile data
    match /users/{userId} {
      // Users can read their own data
      allow read: if request.auth != null && request.auth.uid == userId;
      
      // Users can create their own document during signup
      allow create: if request.auth != null && request.auth.uid == userId;
      
      // Users can update their own data
      allow update: if request.auth != null && request.auth.uid == userId;
    }
    
    // Deny all other access by default
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

3. Click **"Publish"**

---

### Step 6: Verify google-services.json Location

**CRITICAL**: Make sure the file is in the correct location!

```
your_project/
├── android/
│   ├── app/
│   │   ├── google-services.json  ← FILE MUST BE HERE!
│   │   └── build.gradle.kts
│   └── build.gradle.kts
├── lib/
└── pubspec.yaml
```

---

### Step 7: Run the App

```bash
flutter clean
flutter pub get
flutter run
```

---

## 🎉 Testing the Authentication

### Create Test Accounts

#### Teacher Account:

1. Open app → Tap **"Teacher"** button
2. Tap **"Sign Up"**
3. Enter:
   - Name: John Teacher
   - Email: teacher@test.com
   - Password: test123
4. Tap **"Sign Up"**
5. ✅ Should navigate to Teacher Screen

#### Student Account:

1. Go back to role selection
2. Tap **"Student"** button
3. Tap **"Sign Up"**
4. Enter:
   - Name: Jane Student
   - Email: student@test.com
   - Password: test123
5. Tap **"Sign Up"**
6. ✅ Should navigate to Student Screen

### Test Cross-Role Login Protection:

1. Go to **Teacher Login**
2. Try logging in with: `student@test.com`
3. ✅ Should show error: **"This account is registered as a Student. Please use
   the Student login section."**
4. Same test for opposite direction!

---

## 🔍 Verify Firebase Data

After creating accounts, check Firebase Console:

1. Go to **Authentication** → **Users** tab
2. You should see 2 users listed
3. Go to **Firestore Database** → **Data** tab
4. You should see a `users` collection with 2 documents
5. Each document should have: `name`, `email`, `role`, `createdAt`

---

## ❌ Troubleshooting

### Error: "Failed to load FirebaseOptions"

**Solution**:

- Make sure `google-services.json` is in `android/app/` folder
- Run `flutter clean` then `flutter run`

### Error: "User not found"

**Solution**:

- Create an account first using Sign Up
- Make sure you're using the correct email

### Error: "This account is registered as..."

**Solution**:

- ✅ This is CORRECT behavior!
- Use the appropriate login section for your account type

### App crashes on startup

**Solution**:

- Check that `google-services.json` is valid JSON
- Make sure you downloaded it from the correct Firebase project
- Verify package name matches: `com.example.bluetooth_attendance`

---

## 📱 Features Implemented

✅ Role selection screen with Teacher/Student buttons ✅ Separate login screens
for Teachers and Students ✅ Separate signup screens for Teachers and Students
✅ Firebase Authentication integration ✅ Firestore database for user profiles
✅ Role-based access control ✅ Cross-role login prevention with helpful error
messages ✅ Password validation (minimum 6 characters) ✅ Email validation ✅
Secure navigation (can't go back after login)

---

## 🎯 What Happens After Login?

- **Teachers**: Navigate to Teacher Screen (manage attendance, scan for
  students)
- **Students**: Navigate to Student Screen (broadcast presence, mark attendance)

---

## 📞 Need Help?

If you encounter issues:

1. Check the error message in the app
2. Look at Flutter console output
3. Verify all steps above are completed
4. Make sure `google-services.json` is in the correct location
