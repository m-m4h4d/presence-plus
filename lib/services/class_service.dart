import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import '../models/class_model.dart';
import '../models/enrollment.dart';
import '../models/student_profile.dart';

class ClassService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Generate unique 6-character enrollment code
  String _generateEnrollmentCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(6, (index) => chars[random.nextInt(chars.length)]).join();
  }

  // Create a new class
  Future<String> createClass({
    required String teacherId,
    required String teacherName,
    required String className,
    required String section,
    required String semester,
  }) async {
    final classId = _firestore.collection('classes').doc().id;
    final enrollmentCode = _generateEnrollmentCode();

    final classModel = ClassModel(
      id: classId,
      teacherId: teacherId,
      teacherName: teacherName,
      className: className,
      section: section,
      semester: semester,
      enrollmentCode: enrollmentCode,
      enrollmentOpen: true,
      createdAt: DateTime.now(),
    );

    await _firestore.collection('classes').doc(classId).set(classModel.toMap());
    return classId;
  }

  // Get all classes for a teacher
  Future<List<ClassModel>> getTeacherClasses(String teacherId) async {
    final snapshot = await _firestore
        .collection('classes')
        .where('teacherId', isEqualTo: teacherId)
        .get();

    List<ClassModel> classes = [];
    for (var doc in snapshot.docs) {
      final classData = doc.data();
      final enrolledCount = await getEnrolledStudentsCount(doc.id);
      classes.add(ClassModel.fromMap({...classData, 'enrolledCount': enrolledCount}));
    }

    // Sort by createdAt in memory (descending - newest first)
    classes.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return classes;
  }

  // Get all classes with open enrollment
  Future<List<ClassModel>> getOpenClasses() async {
    final snapshot = await _firestore
        .collection('classes')
        .where('enrollmentOpen', isEqualTo: true)
        .get();

    final classes = snapshot.docs.map((doc) => ClassModel.fromMap(doc.data())).toList();
    
    // Sort by createdAt in memory (descending - newest first)
    classes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    
    return classes;
  }

  // Toggle enrollment status
  Future<void> toggleEnrollment(String classId, bool isOpen) async {
    await _firestore.collection('classes').doc(classId).update({
      'enrollmentOpen': isOpen,
    });
  }

  // Enroll student in class using code
  Future<bool> enrollStudent(String studentId, String enrollmentCode) async {
    // Find class by enrollment code
    final classSnapshot = await _firestore
        .collection('classes')
        .where('enrollmentCode', isEqualTo: enrollmentCode.toUpperCase())
        .limit(1)
        .get();

    if (classSnapshot.docs.isEmpty) {
      throw Exception('Invalid enrollment code');
    }

    final classDoc = classSnapshot.docs.first;
    final classData = ClassModel.fromMap(classDoc.data());

    if (!classData.enrollmentOpen) {
      throw Exception('Enrollment is closed for this class');
    }

    // Check if already enrolled
    final existingEnrollment = await _firestore
        .collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .where('classId', isEqualTo: classData.id)
        .get();

    if (existingEnrollment.docs.isNotEmpty) {
      throw Exception('Already enrolled in this class');
    }

    // Create enrollment
    final enrollmentId = _firestore.collection('enrollments').doc().id;
    final enrollment = Enrollment(
      id: enrollmentId,
      studentId: studentId,
      classId: classData.id,
      enrolledAt: DateTime.now(),
    );

    await _firestore.collection('enrollments').doc(enrollmentId).set(enrollment.toMap());
    return true;
  }

  // Get enrolled students for a class
  Future<List<StudentProfile>> getEnrolledStudents(String classId) async {
    final enrollments = await _firestore
        .collection('enrollments')
        .where('classId', isEqualTo: classId)
        .get();

    List<StudentProfile> students = [];
    for (var enrollment in enrollments.docs) {
      final studentId = enrollment.data()['studentId'];
      final studentDoc = await _firestore.collection('student_profiles').doc(studentId).get();
      
      if (studentDoc.exists) {
        students.add(StudentProfile.fromMap(studentDoc.data()!));
      }
    }

    return students;
  }

  // Get enrolled students count
  Future<int> getEnrolledStudentsCount(String classId) async {
    final enrollments = await _firestore
        .collection('enrollments')
        .where('classId', isEqualTo: classId)
        .get();

    return enrollments.docs.length;
  }

  // Get student's enrolled classes
  Future<List<ClassModel>> getStudentClasses(String studentId) async {
    final enrollments = await _firestore
        .collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .get();

    List<ClassModel> classes = [];
    for (var enrollment in enrollments.docs) {
      final classId = enrollment.data()['classId'];
      final classDoc = await _firestore.collection('classes').doc(classId).get();
      
      if (classDoc.exists) {
        classes.add(ClassModel.fromMap(classDoc.data()!));
      }
    }

    return classes;
  }

  // Delete a class
  Future<void> deleteClass(String classId) async {
    // Delete all enrollments
    final enrollments = await _firestore
        .collection('enrollments')
        .where('classId', isEqualTo: classId)
        .get();

    for (var doc in enrollments.docs) {
      await doc.reference.delete();
    }

    // Delete class
    await _firestore.collection('classes').doc(classId).delete();
  }

  // Get class by ID
  Future<ClassModel?> getClassById(String classId) async {
    final doc = await _firestore.collection('classes').doc(classId).get();
    if (doc.exists) {
      return ClassModel.fromMap(doc.data()!);
    }
    return null;
  }

  // Unenroll a student from a class (teacher only)
  Future<void> unenrollStudent(String studentId, String classId) async {
    // Find the enrollment
    final enrollments = await _firestore
        .collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .where('classId', isEqualTo: classId)
        .get();

    if (enrollments.docs.isEmpty) {
      throw Exception('Student is not enrolled in this class');
    }

    // Delete the enrollment
    for (var doc in enrollments.docs) {
      await doc.reference.delete();
    }
  }
}
