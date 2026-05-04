import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/class_model.dart';
import '../models/class_enrollment.dart';
import '../models/student_profile.dart';

class ClassService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generate a unique 6-character enrollment code
  String _generateEnrollmentCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(
      6,
      (index) => chars[random.nextInt(chars.length)],
    ).join();
  }

  /// Create a new class
  Future<String> createClass({
    required String teacherId,
    required String teacherName,
    required String className,
    required String courseCode,
    required String section,
    required String semester,
    required String department,
    int maxStudents = 100,
  }) async {
    final classDoc = _firestore.collection('classes').doc();

    // Generate unique enrollment code
    String enrollmentCode;
    bool isUnique = false;

    do {
      enrollmentCode = _generateEnrollmentCode();
      final existing =
          await _firestore
              .collection('classes')
              .where('enrollmentCode', isEqualTo: enrollmentCode)
              .get();
      isUnique = existing.docs.isEmpty;
    } while (!isUnique);

    debugPrint('Creating class with ID: ${classDoc.id}');
    debugPrint('Enrollment code: $enrollmentCode');
    debugPrint('isEnrollmentOpen: true');

    final classData = {
      'id': classDoc.id,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'className': className,
      'courseCode': courseCode,
      'section': section,
      'semester': semester,
      'department': department,
      'enrollmentCode': enrollmentCode,
      'isEnrollmentOpen': true, // Explicitly set as boolean
      'maxStudents': maxStudents,
      'createdAt': DateTime.now().toIso8601String(),
    };

    debugPrint('Class data to save: $classData');

    await classDoc.set(classData);

    // Verify the data was saved
    final savedDoc = await classDoc.get();
    debugPrint('Saved class data: ${savedDoc.data()}');
    debugPrint(
      'isEnrollmentOpen in saved doc: ${savedDoc.data()?['isEnrollmentOpen']}',
    );

    return classDoc.id;
  }

  /// Get all classes for a teacher
  Future<List<ClassModel>> getTeacherClasses(String teacherId) async {
    try {
      final snapshot =
          await _firestore
              .collection('classes')
              .where('teacherId', isEqualTo: teacherId)
              .orderBy('createdAt', descending: true)
              .get();

      return snapshot.docs
          .map((doc) => ClassModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      // If composite index error, try without orderBy
      debugPrint('Error with orderBy, trying without: $e');
      final snapshot =
          await _firestore
              .collection('classes')
              .where('teacherId', isEqualTo: teacherId)
              .get();

      final classes =
          snapshot.docs
              .map((doc) => ClassModel.fromMap(doc.data(), doc.id))
              .toList();

      // Sort in memory
      classes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return classes;
    }
  }

  /// Get all classes with open enrollment (for students)
  Future<List<ClassModel>> getOpenClasses() async {
    debugPrint('Fetching open classes from Firestore...');
    try {
      debugPrint('Attempting query with orderBy...');
      final snapshot =
          await _firestore
              .collection('classes')
              .where('isEnrollmentOpen', isEqualTo: true)
              .orderBy('createdAt', descending: true)
              .get();

      debugPrint('Query successful! Found ${snapshot.docs.length} documents');

      final classes =
          snapshot.docs.map((doc) {
            debugPrint('Processing class document: ${doc.id}');
            return ClassModel.fromMap(doc.data(), doc.id);
          }).toList();

      debugPrint('Returning ${classes.length} open classes');
      return classes;
    } catch (e) {
      // If composite index error, try without orderBy
      debugPrint('Error with orderBy, trying without: $e');
      try {
        final snapshot =
            await _firestore
                .collection('classes')
                .where('isEnrollmentOpen', isEqualTo: true)
                .get();

        debugPrint(
          'Query without orderBy successful! Found ${snapshot.docs.length} documents',
        );

        final classes =
            snapshot.docs.map((doc) {
              debugPrint('Processing class document: ${doc.id}');
              return ClassModel.fromMap(doc.data(), doc.id);
            }).toList();

        // Sort in memory
        classes.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        debugPrint(
          'Returning ${classes.length} open classes (sorted in memory)',
        );
        return classes;
      } catch (e2) {
        debugPrint('Error even without orderBy: $e2');
        // Last resort: get ALL classes and filter in memory
        try {
          debugPrint('Trying to get all classes and filter locally...');
          final snapshot = await _firestore.collection('classes').get();
          debugPrint(
            'Got ${snapshot.docs.length} total classes from Firestore',
          );

          // Debug: Print all classes and their isEnrollmentOpen status
          for (var doc in snapshot.docs) {
            final data = doc.data();
            debugPrint(
              'Class ${doc.id}: ${data['className']} - isEnrollmentOpen: ${data['isEnrollmentOpen']} (type: ${data['isEnrollmentOpen'].runtimeType})',
            );
          }

          final classes =
              snapshot.docs
                  .map((doc) => ClassModel.fromMap(doc.data(), doc.id))
                  .where((cls) {
                    debugPrint(
                      'Filtering class ${cls.className}: isEnrollmentOpen=${cls.isEnrollmentOpen}',
                    );
                    return cls.isEnrollmentOpen;
                  })
                  .toList();

          classes.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          debugPrint('Filtered to ${classes.length} open classes');
          return classes;
        } catch (e3) {
          debugPrint('Fatal error getting classes: $e3');
          rethrow;
        }
      }
    }
  }

  /// Get a specific class
  Future<ClassModel?> getClass(String classId) async {
    final doc = await _firestore.collection('classes').doc(classId).get();

    if (!doc.exists) return null;

    return ClassModel.fromMap(doc.data()!, doc.id);
  }

  /// Update class
  Future<void> updateClass(String classId, Map<String, dynamic> updates) async {
    updates['updatedAt'] = DateTime.now().toIso8601String();
    await _firestore.collection('classes').doc(classId).update(updates);
  }

  /// Toggle enrollment status
  Future<void> toggleEnrollment(String classId, bool isOpen) async {
    await updateClass(classId, {'isEnrollmentOpen': isOpen});
  }

  /// Delete class
  Future<void> deleteClass(String classId) async {
    // Delete all enrollments first
    final enrollments =
        await _firestore
            .collection('enrollments')
            .where('classId', isEqualTo: classId)
            .get();

    for (var doc in enrollments.docs) {
      await doc.reference.delete();
    }

    // Delete the class
    await _firestore.collection('classes').doc(classId).delete();
  }

  /// Enroll student in class
  Future<String> enrollStudent({
    required String classId,
    required String studentId,
    required String studentName,
    required String studentEmail,
    required String rollNumber,
  }) async {
    debugPrint(
      'Enrolling student: $studentName ($rollNumber) in class: $classId',
    );

    // Check if already enrolled
    final existing =
        await _firestore
            .collection('enrollments')
            .where('classId', isEqualTo: classId)
            .where('studentId', isEqualTo: studentId)
            .get();

    if (existing.docs.isNotEmpty) {
      debugPrint('Student already enrolled');
      throw Exception('Student already enrolled in this class');
    }

    // Check class capacity
    final classDoc = await getClass(classId);
    if (classDoc == null) {
      debugPrint('Class not found');
      throw Exception('Class not found');
    }

    final enrollmentCount = await getEnrollmentCount(classId);
    debugPrint(
      'Current enrollment: $enrollmentCount / ${classDoc.maxStudents}',
    );

    if (enrollmentCount >= classDoc.maxStudents) {
      debugPrint('Class is full');
      throw Exception('Class is full');
    }

    // Create enrollment
    final enrollmentDoc = _firestore.collection('enrollments').doc();

    final enrollment = ClassEnrollment(
      id: enrollmentDoc.id,
      classId: classId,
      studentId: studentId,
      studentName: studentName,
      studentEmail: studentEmail,
      rollNumber: rollNumber,
      status: 'approved',
      enrolledAt: DateTime.now(),
      approvedAt: DateTime.now(),
    );

    await enrollmentDoc.set(enrollment.toMap());
    debugPrint('Enrollment created successfully: ${enrollmentDoc.id}');
    return enrollmentDoc.id;
  }

  /// Get enrollment count for a class
  Future<int> getEnrollmentCount(String classId) async {
    final snapshot =
        await _firestore
            .collection('enrollments')
            .where('classId', isEqualTo: classId)
            .where('status', isEqualTo: 'approved')
            .get();

    return snapshot.docs.length;
  }

  /// Get enrolled students for a class
  Future<List<StudentProfile>> getEnrolledStudents(String classId) async {
    debugPrint('Getting enrolled students for class: $classId');

    final enrollments =
        await _firestore
            .collection('enrollments')
            .where('classId', isEqualTo: classId)
            .where('status', isEqualTo: 'approved')
            .get();

    debugPrint('Found ${enrollments.docs.length} enrollments');

    List<StudentProfile> students = [];

    for (var enrollment in enrollments.docs) {
      final studentId = enrollment.data()['studentId'];
      debugPrint('Loading student: $studentId');

      final studentDoc =
          await _firestore.collection('students').doc(studentId).get();

      if (studentDoc.exists) {
        final student = StudentProfile.fromMap(studentDoc.data()!);
        students.add(student);
        debugPrint('Loaded student: ${student.name} (${student.rollNumber})');
      } else {
        debugPrint('Student document not found: $studentId');
      }
    }

    debugPrint('Total students loaded: ${students.length}');
    return students;
  }

  /// Get student's enrolled classes
  Future<List<ClassModel>> getStudentClasses(String studentId) async {
    final enrollments =
        await _firestore
            .collection('enrollments')
            .where('studentId', isEqualTo: studentId)
            .where('status', isEqualTo: 'approved')
            .get();

    List<ClassModel> classes = [];

    for (var enrollment in enrollments.docs) {
      final classId = enrollment.data()['classId'];
      final classDoc =
          await _firestore.collection('classes').doc(classId).get();

      if (classDoc.exists) {
        classes.add(ClassModel.fromMap(classDoc.data()!, classDoc.id));
      }
    }

    return classes;
  }

  /// Remove student from class
  Future<void> removeStudent(String classId, String studentId) async {
    final enrollments =
        await _firestore
            .collection('enrollments')
            .where('classId', isEqualTo: classId)
            .where('studentId', isEqualTo: studentId)
            .get();

    for (var doc in enrollments.docs) {
      await doc.reference.delete();
    }
  }

  /// Check if student is enrolled in class
  Future<bool> isStudentEnrolled(String classId, String studentId) async {
    final snapshot =
        await _firestore
            .collection('enrollments')
            .where('classId', isEqualTo: classId)
            .where('studentId', isEqualTo: studentId)
            .where('status', isEqualTo: 'approved')
            .get();

    return snapshot.docs.isNotEmpty;
  }

  /// Enroll student using enrollment code
  Future<String> enrollWithCode({
    required String enrollmentCode,
    required String studentId,
    required String studentName,
    required String studentEmail,
    required String rollNumber,
  }) async {
    debugPrint('Enrolling with code: $enrollmentCode');

    // Find class by enrollment code
    final classSnapshot =
        await _firestore
            .collection('classes')
            .where('enrollmentCode', isEqualTo: enrollmentCode.toUpperCase())
            .get();

    if (classSnapshot.docs.isEmpty) {
      debugPrint('No class found with code: $enrollmentCode');
      throw Exception('Invalid enrollment code');
    }

    final classDoc = classSnapshot.docs.first;
    final classModel = ClassModel.fromMap(classDoc.data(), classDoc.id);
    debugPrint('Found class: ${classModel.className} (${classModel.id})');

    if (!classModel.isEnrollmentOpen) {
      debugPrint('Enrollment is closed for this class');
      throw Exception('Enrollment is closed for this class');
    }

    // Check if already enrolled
    final existing =
        await _firestore
            .collection('enrollments')
            .where('classId', isEqualTo: classModel.id)
            .where('studentId', isEqualTo: studentId)
            .get();

    if (existing.docs.isNotEmpty) {
      debugPrint('Student already enrolled');
      throw Exception('You are already enrolled in this class');
    }

    // Enroll student
    debugPrint('Enrolling student in class...');
    return await enrollStudent(
      classId: classModel.id,
      studentId: studentId,
      studentName: studentName,
      studentEmail: studentEmail,
      rollNumber: rollNumber,
    );
  }

  /// Get class by enrollment code
  Future<ClassModel?> getClassByCode(String enrollmentCode) async {
    final snapshot =
        await _firestore
            .collection('classes')
            .where('enrollmentCode', isEqualTo: enrollmentCode.toUpperCase())
            .get();

    if (snapshot.docs.isEmpty) return null;

    return ClassModel.fromMap(
      snapshot.docs.first.data(),
      snapshot.docs.first.id,
    );
  }

  /// Fix existing classes that don't have isEnrollmentOpen field
  /// This is a one-time utility method to update old classes
  Future<void> fixExistingClasses() async {
    debugPrint('Fixing existing classes...');
    try {
      final snapshot = await _firestore.collection('classes').get();
      debugPrint('Found ${snapshot.docs.length} classes to check');

      int fixed = 0;
      for (var doc in snapshot.docs) {
        final data = doc.data();

        // Check if isEnrollmentOpen field exists
        if (!data.containsKey('isEnrollmentOpen')) {
          debugPrint(
            'Fixing class ${doc.id}: ${data['className']} - adding isEnrollmentOpen field',
          );
          await doc.reference.update({'isEnrollmentOpen': true});
          fixed++;
        } else {
          debugPrint(
            'Class ${doc.id}: ${data['className']} - isEnrollmentOpen already exists: ${data['isEnrollmentOpen']}',
          );
        }
      }

      debugPrint('Fixed $fixed classes');
    } catch (e) {
      debugPrint('Error fixing classes: $e');
    }
  }
}
