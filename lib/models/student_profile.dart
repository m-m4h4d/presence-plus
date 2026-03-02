class StudentProfile {
  final String userId;
  final String email;
  final String name;
  final String rollNumber;
  final String bluetoothDeviceId; // Kept for backward compatibility, but no longer used
  final DateTime createdAt;

  StudentProfile({
    required this.userId,
    required this.email,
    required this.name,
    required this.rollNumber,
    required this.bluetoothDeviceId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'email': email,
      'name': name,
      'rollNumber': rollNumber,
      'bluetoothDeviceId': bluetoothDeviceId,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory StudentProfile.fromMap(Map<String, dynamic> map) {
    return StudentProfile(
      userId: map['userId'] ?? '',
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      rollNumber: map['rollNumber'] ?? '',
      bluetoothDeviceId: map['bluetoothDeviceId'] ?? '',
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
