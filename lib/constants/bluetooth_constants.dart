// Bluetooth Constants for Attendance System
// This UUID is used by both students (broadcasting) and teachers (scanning)

class BluetoothConstants {
  // Full 128-bit UUID for the attendance service
  // Using the standard Bluetooth Base UUID format: 0000XXXX-0000-1000-8000-00805F9B34FB
  // Where XXXX is our 16-bit service ID: FF01
  // This is the proper format required by Android BLE APIs
  static const String attendanceServiceUuid = "0000FF01-0000-1000-8000-00805F9B34FB";
  
  // Timeout durations
  static const int scanTimeoutSeconds = 30;
  static const int scanRestartIntervalSeconds = 45;
  
  // Device name format: "RollNo:Name"
  // Example: "CS001:John Doe"
  static String formatDeviceName(String rollNumber, String name) {
    // For BLE advertising, use ONLY roll number to stay within 31-byte packet limit
    // For ultra-strict devices (OPPO, etc.), limit to 4 characters max
    // This ensures: Flags(3) + Name(6) + TxPower(3) = 12 bytes total
    
    // Truncate roll number to 4 characters if longer
    final shortRollNumber = rollNumber.length > 4 
        ? rollNumber.substring(rollNumber.length - 4) // Last 4 digits
        : rollNumber;
    
    return shortRollNumber;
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
