class StudentDevice {
  final String id;
  bool present;
  String? name;
  int? signalStrength;
  DateTime? lastSeen;

  StudentDevice({
    required this.id,
    this.present = true,
    this.name,
    this.signalStrength,
    this.lastSeen,
  });

  String get displayName => name ?? 'Device ${id.substring(0, 8)}...';
}
