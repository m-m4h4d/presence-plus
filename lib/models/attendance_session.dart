class AttendanceSession {
  final String id;
  final String classId;
  final String className;
  final String section;
  final String teacherId;
  final String teacherName;
  final DateTime startTime;
  final DateTime? endTime;
  final String status; // 'active', 'completed'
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
    required this.startTime,
    this.endTime,
    this.status = 'active',
    this.totalStudents = 0,
    this.presentCount = 0,
    this.absentCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'classId': classId,
      'className': className,
      'section': section,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'status': status,
      'totalStudents': totalStudents,
      'presentCount': presentCount,
      'absentCount': absentCount,
    };
  }

  factory AttendanceSession.fromMap(Map<String, dynamic> map, String id) {
    return AttendanceSession(
      id: id,
      classId: map['classId'] ?? '',
      className: map['className'] ?? '',
      section: map['section'] ?? '',
      teacherId: map['teacherId'] ?? '',
      teacherName: map['teacherName'] ?? '',
      startTime: DateTime.parse(map['startTime']),
      endTime: map['endTime'] != null ? DateTime.parse(map['endTime']) : null,
      status: map['status'] ?? 'active',
      totalStudents: map['totalStudents'] ?? 0,
      presentCount: map['presentCount'] ?? 0,
      absentCount: map['absentCount'] ?? 0,
    );
  }

  AttendanceSession copyWith({
    String? id,
    String? classId,
    String? className,
    String? section,
    String? teacherId,
    String? teacherName,
    DateTime? startTime,
    DateTime? endTime,
    String? status,
    int? totalStudents,
    int? presentCount,
    int? absentCount,
  }) {
    return AttendanceSession(
      id: id ?? this.id,
      classId: classId ?? this.classId,
      className: className ?? this.className,
      section: section ?? this.section,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
      totalStudents: totalStudents ?? this.totalStudents,
      presentCount: presentCount ?? this.presentCount,
      absentCount: absentCount ?? this.absentCount,
    );
  }
}
