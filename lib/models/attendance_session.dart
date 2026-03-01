class AttendanceSession {
  final String id;
  final String classId;
  final String className;
  final String section;
  final String teacherId;
  final String teacherName;
  final DateTime sessionDate;
  final DateTime startTime;
  final DateTime? endTime;
  final bool isActive;
  final int totalStudents;
  final int presentCount;
  final int absentCount;

  AttendanceSession({
    required this.id,
    required this.classId,
    required this.className,
    required this.section,
    required this.teacherId,
    required this.teacherName,
    required this.sessionDate,
    required this.startTime,
    this.endTime,
    required this.isActive,
    required this.totalStudents,
    required this.presentCount,
    required this.absentCount,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'classId': classId,
      'className': className,
      'section': section,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'sessionDate': sessionDate.toIso8601String(),
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'isActive': isActive,
      'totalStudents': totalStudents,
      'presentCount': presentCount,
      'absentCount': absentCount,
    };
  }

  factory AttendanceSession.fromMap(Map<String, dynamic> map) {
    return AttendanceSession(
      id: map['id'] ?? '',
      classId: map['classId'] ?? '',
      className: map['className'] ?? '',
      section: map['section'] ?? '',
      teacherId: map['teacherId'] ?? '',
      teacherName: map['teacherName'] ?? '',
      sessionDate: DateTime.parse(map['sessionDate']),
      startTime: DateTime.parse(map['startTime']),
      endTime: map['endTime'] != null ? DateTime.parse(map['endTime']) : null,
      isActive: map['isActive'] ?? false,
      totalStudents: map['totalStudents'] ?? 0,
      presentCount: map['presentCount'] ?? 0,
      absentCount: map['absentCount'] ?? 0,
    );
  }
}
