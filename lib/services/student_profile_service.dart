import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_profile.dart';

class StudentProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Save or update student profile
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
      bluetoothDeviceId: bluetoothDeviceId,
      createdAt: DateTime.now(),
    );

    await _firestore
        .collection('students')
        .doc(userId)
        .set(profile.toMap());
  }

  /// Get student profile by userId
  Future<StudentProfile?> getProfile(String userId) async {
    final doc = await _firestore
        .collection('students')
        .doc(userId)
        .get();

    if (!doc.exists) return null;

    return StudentProfile.fromMap(doc.data()!);
  }

  /// Update Bluetooth device ID
  Future<void> updateBluetoothDeviceId(String userId, String bluetoothDeviceId) async {
    await _firestore
        .collection('students')
        .doc(userId)
        .update({'bluetoothDeviceId': bluetoothDeviceId});
  }
}
