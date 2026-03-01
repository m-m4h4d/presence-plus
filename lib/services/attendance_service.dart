import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attendance_session.dart';
import '../models/attendance_record.dart';
import '../models/student_profile.dart';

class AttendanceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create a new attendance session
  Future<String> createSession({
    required String classId,
    required String className,
    required String section,
    required String teacherId,
    required String teacherName,
    required List<StudentProfile> students,
  }) async {
    final sessionId = _firestore.collection('attendance_sessions').doc().id;
    final now = DateTime.now();

    final session = AttendanceSession(
      id: sessionId,
      classId: classId,
      className: className,
      section: section,
      teacherId: teacherId,
      teacherName: teacherName,
      sessionDate: now,
      startTime: now,
      isActive: true,
      totalStudents: students.length,
      presentCount: 0,
      absentCount: students.length,
    );

    // Create session
    await _firestore.collection('attendance_sessions').doc(sessionId).set(session.toMap());

    // Create attendance records for all students (initially absent)
    for (var student in students) {
      final recordId = _firestore.collection('attendance_records').doc().id;
      final record = AttendanceRecord(
        id: recordId,
        sessionId: sessionId,
        studentId: student.userId,
        studentName: student.name,
        rollNumber: student.rollNumber,
        bluetoothId: student.bluetoothDeviceId,
        status: 'absent',
        markingMethod: 'manual',
      );

      await _firestore.collection('attendance_records').doc(recordId).set(record.toMap());
    }

    return sessionId;
  }

  // Get attendance records for a session
  Future<List<AttendanceRecord>> getSessionRecords(String sessionId) async {
    final snapshot = await _firestore
        .collection('attendance_records')
        .where('sessionId', isEqualTo: sessionId)
        .get();

    return snapshot.docs.map((doc) => AttendanceRecord.fromMap(doc.data())).toList();
  }

  // Mark student as present
  Future<void> markPresent({
    required String sessionId,
    required String studentId,
    required String markingMethod,
  }) async {
    // Find the record
    final snapshot = await _firestore
        .collection('attendance_records')
        .where('sessionId', isEqualTo: sessionId)
        .where('studentId', isEqualTo: studentId)
        .get();

    if (snapshot.docs.isEmpty) return;

    final recordId = snapshot.docs.first.id;
    await _firestore.collection('attendance_records').doc(recordId).update({
      'status': 'present',
      'markingMethod': markingMethod,
      'markedAt': DateTime.now().toIso8601String(),
    });

    // Update session counts
    await _updateSessionCounts(sessionId);
  }

  // Mark student as absent
  Future<void> markAbsent({
    required String sessionId,
    required String studentId,
  }) async {
    // Find the record
    final snapshot = await _firestore
        .collection('attendance_records')
        .where('sessionId', isEqualTo: sessionId)
        .where('studentId', isEqualTo: studentId)
        .get();

    if (snapshot.docs.isEmpty) return;

    final recordId = snapshot.docs.first.id;
    await _firestore.collection('attendance_records').doc(recordId).update({
      'status': 'absent',
      'markingMethod': 'manual',
      'markedAt': null,
    });

    // Update session counts
    await _updateSessionCounts(sessionId);
  }

  // Update session present/absent counts
  Future<void> _updateSessionCounts(String sessionId) async {
    final records = await getSessionRecords(sessionId);
    final presentCount = records.where((r) => r.status == 'present').length;
    final absentCount = records.where((r) => r.status == 'absent').length;

    await _firestore.collection('attendance_sessions').doc(sessionId).update({
      'presentCount': presentCount,
      'absentCount': absentCount,
    });
  }

  // Public method to update session counts
  Future<void> updateSessionCounts(String sessionId, int presentCount, int absentCount) async {
    await _firestore.collection('attendance_sessions').doc(sessionId).update({
      'presentCount': presentCount,
      'absentCount': absentCount,
    });
  }

  // End attendance session
  Future<void> endSession(String sessionId) async {
    await _firestore.collection('attendance_sessions').doc(sessionId).update({
      'isActive': false,
      'endTime': DateTime.now().toIso8601String(),
    });
  }

  // Get session by ID
  Future<AttendanceSession?> getSession(String sessionId) async {
    final doc = await _firestore.collection('attendance_sessions').doc(sessionId).get();
    if (doc.exists) {
      return AttendanceSession.fromMap(doc.data()!);
    }
    return null;
  }

  // Get all sessions for a class
  Future<List<AttendanceSession>> getClassSessions(String classId) async {
    final snapshot = await _firestore
        .collection('attendance_sessions')
        .where('classId', isEqualTo: classId)
        .get();

    final sessions = snapshot.docs.map((doc) => AttendanceSession.fromMap(doc.data())).toList();
    sessions.sort((a, b) => b.sessionDate.compareTo(a.sessionDate));
    return sessions;
  }

  // Get all sessions for a teacher
  Future<List<AttendanceSession>> getTeacherSessions(String teacherId) async {
    final snapshot = await _firestore
        .collection('attendance_sessions')
        .where('teacherId', isEqualTo: teacherId)
        .get();

    final sessions = snapshot.docs.map((doc) => AttendanceSession.fromMap(doc.data())).toList();
    sessions.sort((a, b) => b.sessionDate.compareTo(a.sessionDate));
    return sessions;
  }

  // Delete a session and all its records
  Future<void> deleteSession(String sessionId) async {
    // Delete all attendance records for this session
    final records = await _firestore
        .collection('attendance_records')
        .where('sessionId', isEqualTo: sessionId)
        .get();

    for (var doc in records.docs) {
      await doc.reference.delete();
    }

    // Delete the session
    await _firestore.collection('attendance_sessions').doc(sessionId).delete();
  }
}
