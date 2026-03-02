// Bluetooth Constants for Attendance System
// This UUID is used by both students (broadcasting) and teachers (scanning)

class BluetoothConstants {
  // 16-bit UUID for the entire app - all students broadcast with this UUID
  // Using short UUID to save 14 bytes in advertising packet
  // 128-bit UUID: 18 bytes (16 + 2 header)
  // 16-bit UUID: 4 bytes (2 + 2 header)
  // Savings: 14 bytes - allows 6-digit roll number to fit within 31-byte limit
  static const String attendanceServiceUuid = "FF01";
  
  // Timeout durations
  static const int scanTimeoutSeconds = 30;
  static const int scanRestartIntervalSeconds = 45;
  
  // Device name format: "RollNo:Name"
  // Example: "CS001:John Doe"
  static String formatDeviceName(String rollNumber, String name) {
    // For BLE advertising, use ONLY roll number to stay within 31-byte packet limit
    // UUID (16 bytes) + Flags (3 bytes) + Overhead (5 bytes) = 24 bytes
    // This leaves only 7 bytes for device name
    // So we use just the roll number (typically 6 characters)
    return rollNumber;
  }
  
  // Parse device name back to components
  static Map<String, String>? parseDeviceName(String deviceName) {
    // Since we're only using roll number now, return it as both
    if (deviceName.isNotEmpty) {
      return {
        'rollNumber': deviceName,
        'name': deviceName, // Will be looked up from enrolled students
      };
    }
    return null;
  }
}
