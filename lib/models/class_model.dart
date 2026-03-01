class ClassModel {
  final String id;
  final String teacherId;
  final String teacherName;
  final String className;
  final String section;
  final String semester;
  final String enrollmentCode;
  final bool enrollmentOpen;
  final DateTime createdAt;
  final int enrolledCount;

  ClassModel({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.className,
    required this.section,
    required this.semester,
    required this.enrollmentCode,
    required this.enrollmentOpen,
    required this.createdAt,
    this.enrolledCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'className': className,
      'section': section,
      'semester': semester,
      'enrollmentCode': enrollmentCode,
      'enrollmentOpen': enrollmentOpen,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ClassModel.fromMap(Map<String, dynamic> map) {
    return ClassModel(
      id: map['id'] ?? '',
      teacherId: map['teacherId'] ?? '',
      teacherName: map['teacherName'] ?? '',
      className: map['className'] ?? '',
      section: map['section'] ?? '',
      semester: map['semester'] ?? '',
      enrollmentCode: map['enrollmentCode'] ?? '',
      enrollmentOpen: map['enrollmentOpen'] ?? true,
      createdAt: DateTime.parse(map['createdAt']),
      enrolledCount: map['enrolledCount'] ?? 0,
    );
  }
}
