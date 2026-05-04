class ClassEnrollment {
  final String id;
  final String classId;
  final String studentId;
  final String studentName;
  final String studentEmail;
  final String rollNumber;
  final String status; // 'pending', 'approved', 'rejected'
  final DateTime enrolledAt;
  final DateTime? approvedAt;

  ClassEnrollment({
    required this.id,
    required this.classId,
    required this.studentId,
    required this.studentName,
    required this.studentEmail,
    required this.rollNumber,
    this.status = 'approved',
    required this.enrolledAt,
    this.approvedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'classId': classId,
      'studentId': studentId,
      'studentName': studentName,
      'studentEmail': studentEmail,
      'rollNumber': rollNumber,
      'status': status,
      'enrolledAt': enrolledAt.toIso8601String(),
      'approvedAt': approvedAt?.toIso8601String(),
    };
  }

  factory ClassEnrollment.fromMap(Map<String, dynamic> map, String id) {
    return ClassEnrollment(
      id: id,
      classId: map['classId'] ?? '',
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
      studentEmail: map['studentEmail'] ?? '',
      rollNumber: map['rollNumber'] ?? '',
      status: map['status'] ?? 'approved',
      enrolledAt: DateTime.parse(map['enrolledAt']),
      approvedAt:
          map['approvedAt'] != null ? DateTime.parse(map['approvedAt']) : null,
    );
  }
}
