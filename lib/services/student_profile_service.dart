import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_profile.dart';

class StudentProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create or update student profile
  Future<void> saveProfile({
    required String userId,
    required String email,
    required String name,
    required String rollNumber,
    required String bluetoothDeviceId,
  }) async {
    final profile = StudentProfile(
      userId: userId,
      email: email,
      name: name,
      rollNumber: rollNumber,
      bluetoothDeviceId: bluetoothDeviceId.toUpperCase(),
      createdAt: DateTime.now(),
    );

    await _firestore.collection('student_profiles').doc(userId).set(profile.toMap());
  }

  // Get student profile
  Future<StudentProfile?> getProfile(String userId) async {
    final doc = await _firestore.collection('student_profiles').doc(userId).get();
    
    if (doc.exists) {
      return StudentProfile.fromMap(doc.data()!);
    }
    return null;
  }

  // Check if profile exists
  Future<bool> hasProfile(String userId) async {
    final doc = await _firestore.collection('student_profiles').doc(userId).get();
    return doc.exists;
  }

  // Update Bluetooth device ID
  Future<void> updateBluetoothId(String userId, String bluetoothDeviceId) async {
    await _firestore.collection('student_profiles').doc(userId).update({
      'bluetoothDeviceId': bluetoothDeviceId.toUpperCase(),
    });
  }
}
