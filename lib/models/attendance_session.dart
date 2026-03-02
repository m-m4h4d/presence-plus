class AttendanceSession {
  final int? id;
  final DateTime date;
  final int totalDevices;
  final int presentCount;
  final String? notes;

  AttendanceSession({
    this.id,
    required this.date,
    required this.totalDevices,
    required this.presentCount,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'total_devices': totalDevices,
      'present_count': presentCount,
      'notes': notes,
    };
  }

  factory AttendanceSession.fromMap(Map<String, dynamic> map) {
    return AttendanceSession(
      id: map['id'],
      date: DateTime.parse(map['date']),
      totalDevices: map['total_devices'],
      presentCount: map['present_count'],
      notes: map['notes'],
    );
  }
}