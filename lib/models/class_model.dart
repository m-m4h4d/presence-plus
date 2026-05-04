class ClassModel {
  final String id;
  final String teacherId;
  final String teacherName;
  final String className;
  final String courseCode;
  final String section;
  final String semester;
  final String department;
  final String enrollmentCode; // Unique code for students to join
  final bool isEnrollmentOpen;
  final int maxStudents;
  final DateTime createdAt;
  final DateTime? updatedAt;

  ClassModel({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.className,
    required this.courseCode,
    required this.section,
    required this.semester,
    required this.department,
    required this.enrollmentCode,
    this.isEnrollmentOpen = true,
    this.maxStudents = 100,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'className': className,
      'courseCode': courseCode,
      'section': section,
      'semester': semester,
      'department': department,
      'enrollmentCode': enrollmentCode,
      'isEnrollmentOpen': isEnrollmentOpen,
      'maxStudents': maxStudents,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory ClassModel.fromMap(Map<String, dynamic> map, String id) {
    return ClassModel(
      id: id,
      teacherId: map['teacherId'] ?? '',
      teacherName: map['teacherName'] ?? '',
      className: map['className'] ?? '',
      courseCode: map['courseCode'] ?? '',
      section: map['section'] ?? '',
      semester: map['semester'] ?? '',
      department: map['department'] ?? '',
      enrollmentCode: map['enrollmentCode'] ?? '',
      isEnrollmentOpen: map['isEnrollmentOpen'] ?? true,
      maxStudents: map['maxStudents'] ?? 100,
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt:
          map['updatedAt'] != null ? DateTime.parse(map['updatedAt']) : null,
    );
  }

  ClassModel copyWith({
    String? id,
    String? teacherId,
    String? teacherName,
    String? className,
    String? courseCode,
    String? section,
    String? semester,
    String? department,
    String? enrollmentCode,
    bool? isEnrollmentOpen,
    int? maxStudents,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ClassModel(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      className: className ?? this.className,
      courseCode: courseCode ?? this.courseCode,
      section: section ?? this.section,
      semester: semester ?? this.semester,
      department: department ?? this.department,
      enrollmentCode: enrollmentCode ?? this.enrollmentCode,
      isEnrollmentOpen: isEnrollmentOpen ?? this.isEnrollmentOpen,
      maxStudents: maxStudents ?? this.maxStudents,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
