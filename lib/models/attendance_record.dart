class AttendanceRecord {
  final int? id;
  final int sessionId;
  final String deviceId;
  final String deviceName;
  final bool isPresent;
  final int? signalStrength;
  final DateTime timestamp;

  AttendanceRecord({
    this.id,
    required this.sessionId,
    required this.deviceId,
    required this.deviceName,
    required this.isPresent,
    this.signalStrength,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'device_id': deviceId,
      'device_name': deviceName,
      'is_present': isPresent ? 1 : 0,
      'signal_strength': signalStrength,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      id: map['id'],
      sessionId: map['session_id'],
      deviceId: map['device_id'],
      deviceName: map['device_name'],
      isPresent: map['is_present'] == 1,
      signalStrength: map['signal_strength'],
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}
