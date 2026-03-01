class Enrollment {
  final String id;
  final String studentId;
  final String classId;
  final DateTime enrolledAt;

  Enrollment({
    required this.id,
    required this.studentId,
    required this.classId,
    required this.enrolledAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'studentId': studentId,
      'classId': classId,
      'enrolledAt': enrolledAt.toIso8601String(),
    };
  }

  factory Enrollment.fromMap(Map<String, dynamic> map) {
    return Enrollment(
      id: map['id'] ?? '',
      studentId: map['studentId'] ?? '',
      classId: map['classId'] ?? '',
      enrolledAt: DateTime.parse(map['enrolledAt']),
    );
  }
}
