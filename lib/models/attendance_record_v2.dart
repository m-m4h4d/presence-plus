class AttendanceRecordV2 {
  final String id;
  final String sessionId;
  final String studentId;
  final String studentName;
  final String rollNumber;
  final String status; // 'present', 'absent'
  final String markingMethod; // 'auto', 'manual'
  final DateTime? markedAt;
  final int? signalStrength;

  AttendanceRecordV2({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.studentName,
    required this.rollNumber,
    this.status = 'absent',
    this.markingMethod = 'manual',
    this.markedAt,
    this.signalStrength,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sessionId': sessionId,
      'studentId': studentId,
      'studentName': studentName,
      'rollNumber': rollNumber,
      'status': status,
      'markingMethod': markingMethod,
      'markedAt': markedAt?.toIso8601String(),
      'signalStrength': signalStrength,
    };
  }

  factory AttendanceRecordV2.fromMap(Map<String, dynamic> map, String id) {
    return AttendanceRecordV2(
      id: id,
      sessionId: map['sessionId'] ?? '',
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
      rollNumber: map['rollNumber'] ?? '',
      status: map['status'] ?? 'absent',
      markingMethod: map['markingMethod'] ?? 'manual',
      markedAt:
          map['markedAt'] != null ? DateTime.parse(map['markedAt']) : null,
      signalStrength: map['signalStrength'],
    );
  }
}
