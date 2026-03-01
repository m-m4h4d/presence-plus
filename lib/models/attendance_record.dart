class AttendanceRecord {
  final String id;
  final String sessionId;
  final String studentId;
  final String studentName;
  final String rollNumber;
  final String bluetoothId;
  final String status; // 'present', 'absent'
  final String markingMethod; // 'auto', 'manual'
  final DateTime? markedAt;

  AttendanceRecord({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.studentName,
    required this.rollNumber,
    required this.bluetoothId,
    required this.status,
    required this.markingMethod,
    this.markedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sessionId': sessionId,
      'studentId': studentId,
      'studentName': studentName,
      'rollNumber': rollNumber,
      'bluetoothId': bluetoothId,
      'status': status,
      'markingMethod': markingMethod,
      'markedAt': markedAt?.toIso8601String(),
    };
  }

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      id: map['id'] ?? '',
      sessionId: map['sessionId'] ?? '',
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
      rollNumber: map['rollNumber'] ?? '',
      bluetoothId: map['bluetoothId'] ?? '',
      status: map['status'] ?? 'absent',
      markingMethod: map['markingMethod'] ?? 'manual',
      markedAt: map['markedAt'] != null ? DateTime.parse(map['markedAt']) : null,
    );
  }

  AttendanceRecord copyWith({
    String? status,
    String? markingMethod,
    DateTime? markedAt,
  }) {
    return AttendanceRecord(
      id: id,
      sessionId: sessionId,
      studentId: studentId,
      studentName: studentName,
      rollNumber: rollNumber,
      bluetoothId: bluetoothId,
      status: status ?? this.status,
      markingMethod: markingMethod ?? this.markingMethod,
      markedAt: markedAt ?? this.markedAt,
    );
  }
}
