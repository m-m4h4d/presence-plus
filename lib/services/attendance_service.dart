import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/attendance_session.dart';
import '../models/attendance_record_v2.dart';
import '../models/student_profile.dart';

class AttendanceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<Map<String, dynamic>> createSession({
    required String classId,
    required String className,
    required String section,
    required String teacherId,
    required String teacherName,
    required List<StudentProfile> students,
    required String teacherDeviceName,
  }) async {
    final sessionDoc = _firestore.collection('attendance_sessions').doc();
    final sessionUuid = const Uuid().v4();

    final sessionMap = {
      'id': sessionDoc.id,
      'classId': classId,
      'className': className,
      'section': section,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'startTime': DateTime.now().toIso8601String(),
      'status': 'active',
      'totalStudents': students.length,
      'presentCount': 0,
      'absentCount': students.length,
      'sessionUuid': sessionUuid,
      'teacherDeviceName': teacherDeviceName, // BT name for student scanning
    };

    await sessionDoc.set(sessionMap);

    // Create attendance records for all students (initially absent)
    final batch = _firestore.batch();
    for (var student in students) {
      final recordDoc =
          _firestore
              .collection('attendance_sessions')
              .doc(sessionDoc.id)
              .collection('records')
              .doc();

      final record = AttendanceRecordV2(
        id: recordDoc.id,
        sessionId: sessionDoc.id,
        studentId: student.userId,
        studentName: student.name,
        rollNumber: student.rollNumber,
        status: 'absent',
      );

      batch.set(recordDoc, record.toMap());
    }

    await batch.commit();
    return sessionMap;
  }

  /// Get attendance records for a session
  Future<List<AttendanceRecordV2>> getSessionRecords(String sessionId) async {
    final snapshot =
        await _firestore
            .collection('attendance_sessions')
            .doc(sessionId)
            .collection('records')
            .get();

    return snapshot.docs
        .map((doc) => AttendanceRecordV2.fromMap(doc.data(), doc.id))
        .toList();
  }

  /// Mark student as present
  Future<void> markPresent({
    required String sessionId,
    required String studentId,
    String markingMethod = 'manual',
    int? signalStrength,
  }) async {
    final recordsSnapshot =
        await _firestore
            .collection('attendance_sessions')
            .doc(sessionId)
            .collection('records')
            .where('studentId', isEqualTo: studentId)
            .get();

    if (recordsSnapshot.docs.isEmpty) return;

    final recordDoc = recordsSnapshot.docs.first;
    await recordDoc.reference.update({
      'status': 'present',
      'markingMethod': markingMethod,
      'markedAt': DateTime.now().toIso8601String(),
      'signalStrength': signalStrength,
    });

    // Update session counts
    await _updateSessionCounts(sessionId);
  }

  /// Mark student as absent
  Future<void> markAbsent({
    required String sessionId,
    required String studentId,
  }) async {
    final recordsSnapshot =
        await _firestore
            .collection('attendance_sessions')
            .doc(sessionId)
            .collection('records')
            .where('studentId', isEqualTo: studentId)
            .get();

    if (recordsSnapshot.docs.isEmpty) return;

    final recordDoc = recordsSnapshot.docs.first;
    await recordDoc.reference.update({
      'status': 'absent',
      'markedAt': null,
      'signalStrength': null,
    });

    // Update session counts
    await _updateSessionCounts(sessionId);
  }

  /// Update session present/absent counts
  Future<void> _updateSessionCounts(String sessionId) async {
    final records = await getSessionRecords(sessionId);
    final presentCount = records.where((r) => r.status == 'present').length;
    final absentCount = records.where((r) => r.status == 'absent').length;

    await _firestore.collection('attendance_sessions').doc(sessionId).update({
      'presentCount': presentCount,
      'absentCount': absentCount,
    });
  }

  /// End attendance session
  Future<void> endSession(String sessionId) async {
    await _firestore.collection('attendance_sessions').doc(sessionId).update({
      'status': 'completed',
      'endTime': DateTime.now().toIso8601String(),
    });
  }

  /// Get attendance session
  Future<AttendanceSession?> getSession(String sessionId) async {
    final doc =
        await _firestore.collection('attendance_sessions').doc(sessionId).get();

    if (!doc.exists) return null;

    return AttendanceSession.fromMap(doc.data()!, doc.id);
  }

  /// Get active session for student — returns sessionId, sessionUuid, and teacherDeviceName
  Future<Map<String, dynamic>?> getActiveSessionForStudent(
    String studentId,
  ) async {
    try {
      final sessionsSnapshot =
          await _firestore
              .collection('attendance_sessions')
              .where('status', isEqualTo: 'active')
              .get();

      for (var doc in sessionsSnapshot.docs) {
        final recordSnapshot =
            await doc.reference
                .collection('records')
                .where('studentId', isEqualTo: studentId)
                .get();

        if (recordSnapshot.docs.isNotEmpty) {
          final data = doc.data();
          if (data.containsKey('sessionUuid')) {
            return {
              'sessionId': doc.id,
              'sessionUuid': data['sessionUuid'],
              'teacherDeviceName': data['teacherDeviceName'] ?? '',
            };
          }
        }
      }
    } catch (e) {
      debugPrint('Error getting active session: $e');
    }
    return null;
  }

  /// Get active session for a specific class — returns sessionId, sessionUuid, and teacherDeviceName
  Future<Map<String, dynamic>?> getActiveSessionForClass(String classId) async {
    try {
      final sessionsSnapshot =
          await _firestore
              .collection('attendance_sessions')
              .where('status', isEqualTo: 'active')
              .get();

      var classSessions =
          sessionsSnapshot.docs
              .where((doc) => doc.data()['classId'] == classId)
              .toList();

      if (classSessions.isNotEmpty) {
        classSessions.sort((a, b) {
          final timeA = a.data()['startTime'] as String? ?? '';
          final timeB = b.data()['startTime'] as String? ?? '';
          return timeB.compareTo(timeA);
        });

        final doc = classSessions.first;
        final data = doc.data();
        if (data.containsKey('sessionUuid')) {
          return {
            'sessionId': doc.id,
            'sessionUuid': data['sessionUuid'],
            'teacherDeviceName': data['teacherDeviceName'] ?? '',
          };
        }
      }
    } catch (e) {
      debugPrint('Error getting active session: $e');
    }
    return null;
  }

  /// Get all attendance sessions for a class
  Future<List<AttendanceSession>> getClassAttendanceHistory(
    String classId,
  ) async {
    final snapshot =
        await _firestore
            .collection('attendance_sessions')
            .where('classId', isEqualTo: classId)
            .orderBy('startTime', descending: true)
            .get();

    return snapshot.docs
        .map((doc) => AttendanceSession.fromMap(doc.data(), doc.id))
        .toList();
  }

  /// Get attendance history for a student in a class
  Future<List<Map<String, dynamic>>> getStudentAttendanceHistory({
    required String classId,
    required String studentId,
  }) async {
    final sessions = await getClassAttendanceHistory(classId);
    List<Map<String, dynamic>> history = [];

    for (var session in sessions) {
      final records = await getSessionRecords(session.id);
      final studentRecord =
          records.where((r) => r.studentId == studentId).firstOrNull;

      if (studentRecord != null) {
        history.add({'session': session, 'record': studentRecord});
      }
    }

    return history;
  }

  /// Export attendance to CSV file
  Future<String> exportToCSV({
    required String sessionId,
    bool shareFile = true,
  }) async {
    final session = await getSession(sessionId);
    if (session == null) throw Exception('Session not found');

    final records = await getSessionRecords(sessionId);

    // Sort records by roll number
    records.sort((a, b) => a.rollNumber.compareTo(b.rollNumber));

    // Create CSV data
    List<List<dynamic>> csvData = [
      // Header row
      [
        'Roll Number',
        'Student Name',
        'Status',
        'Marking Method',
        'Marked At',
        'Signal Strength (dBm)',
      ],
    ];

    // Data rows
    for (var record in records) {
      csvData.add([
        record.rollNumber,
        record.studentName,
        record.status.toUpperCase(),
        record.markingMethod.toUpperCase(),
        record.markedAt != null
            ? DateFormat('yyyy-MM-dd HH:mm:ss').format(record.markedAt!)
            : 'N/A',
        record.signalStrength?.toString() ?? 'N/A',
      ]);
    }

    // Add summary at the end
    csvData.addAll([
      [],
      ['SUMMARY'],
      ['Class', session.className],
      ['Section', session.section],
      ['Teacher', session.teacherName],
      ['Date', DateFormat('yyyy-MM-dd').format(session.startTime)],
      ['Time', DateFormat('HH:mm:ss').format(session.startTime)],
      ['Total Students', session.totalStudents.toString()],
      ['Present', session.presentCount.toString()],
      ['Absent', session.absentCount.toString()],
      [
        'Attendance %',
        '${((session.presentCount / session.totalStudents) * 100).toStringAsFixed(1)}%',
      ],
    ]);

    // Convert to CSV string
    String csv = const CsvEncoder().convert(csvData);

    // Save to file
    final directory = await getApplicationDocumentsDirectory();
    final fileName =
        'attendance_${session.className}_${session.section}_${DateFormat('yyyyMMdd_HHmmss').format(session.startTime)}.csv';
    final filePath = '${directory.path}/$fileName';
    final file = File(filePath);
    await file.writeAsString(csv);

    // Share file if requested
    if (shareFile) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath)],
          subject: 'Attendance Report - ${session.className} ${session.section}',
          text:
              'Attendance report for ${session.className} (${session.section}) on ${DateFormat('yyyy-MM-dd').format(session.startTime)}',
        ),
      );
    }

    return filePath;
  }

  /// Export class attendance history to CSV
  Future<String> exportClassHistoryToCSV({
    required String classId,
    bool shareFile = true,
  }) async {
    final sessions = await getClassAttendanceHistory(classId);

    if (sessions.isEmpty) throw Exception('No attendance sessions found');

    final firstSession = sessions.first;

    // Get all students from the first session
    final firstRecords = await getSessionRecords(firstSession.id);
    final students =
        firstRecords
            .map(
              (r) => {
                'rollNumber': r.rollNumber,
                'name': r.studentName,
                'studentId': r.studentId,
              },
            )
            .toList();

    // Sort by roll number
    students.sort(
      (a, b) =>
          a['rollNumber'].toString().compareTo(b['rollNumber'].toString()),
    );

    // Create CSV header
    List<List<dynamic>> csvData = [
      [
        'Roll Number',
        'Student Name',
        ...sessions.map((s) => DateFormat('yyyy-MM-dd').format(s.startTime)),
        'Total Present',
        'Total Absent',
        'Attendance %',
      ],
    ];

    // Create data rows
    for (var student in students) {
      List<dynamic> row = [student['rollNumber'], student['name']];

      int totalPresent = 0;
      int totalSessions = sessions.length;

      // Add attendance status for each session
      for (var session in sessions) {
        final records = await getSessionRecords(session.id);
        final studentRecord =
            records
                .where((r) => r.studentId == student['studentId'])
                .firstOrNull;

        if (studentRecord != null) {
          row.add(studentRecord.status == 'present' ? 'P' : 'A');
          if (studentRecord.status == 'present') totalPresent++;
        } else {
          row.add('N/A');
        }
      }

      // Add summary columns
      row.add(totalPresent);
      row.add(totalSessions - totalPresent);
      row.add('${((totalPresent / totalSessions) * 100).toStringAsFixed(1)}%');

      csvData.add(row);
    }

    // Convert to CSV string
    String csv = const CsvEncoder().convert(csvData);

    // Save to file
    final directory = await getApplicationDocumentsDirectory();
    final fileName =
        'attendance_history_${firstSession.className}_${firstSession.section}_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
    final filePath = '${directory.path}/$fileName';
    final file = File(filePath);
    await file.writeAsString(csv);

    // Share file if requested
    if (shareFile) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath)],
          subject:
              'Attendance History - ${firstSession.className} ${firstSession.section}',
          text:
              'Complete attendance history for ${firstSession.className} (${firstSession.section})',
        ),
      );
    }

    return filePath;
  }

  /// Delete an attendance session and its records
  Future<void> deleteSession(String sessionId) async {
    // Delete all records in subcollection
    final recordsSnapshot = await _firestore
        .collection('attendance_sessions')
        .doc(sessionId)
        .collection('records')
        .get();

    final batch = _firestore.batch();
    for (var doc in recordsSnapshot.docs) {
      batch.delete(doc.reference);
    }
    
    // Commit batch deletion of records
    if (recordsSnapshot.docs.isNotEmpty) {
      await batch.commit();
    }

    // Delete session document
    await _firestore.collection('attendance_sessions').doc(sessionId).delete();
  }
}
