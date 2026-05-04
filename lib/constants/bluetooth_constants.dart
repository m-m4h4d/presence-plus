import 'dart:convert';
import 'package:crypto/crypto.dart';

// Bluetooth Constants for Attendance System
class BluetoothConstants {
  // Base UUID for the attendance service
  static const String attendanceServiceUuid =
      "0000FF01-0000-1000-8000-00805F9B34FB";

  // Timeout durations
  static const int scanTimeoutSeconds = 30;
  static const int scanRestartIntervalSeconds = 45;

  // Generate a unique, deterministic 128-bit UUID from a student's roll number
  static String generateStudentUuid(String rollNumber) {
    final bytes = utf8.encode(rollNumber.trim().toLowerCase());
    final digest = md5.convert(bytes);
    final hexStr =
        digest
            .toString()
            .toLowerCase(); // strict lowercase for Android UUID parser
    // Format as standard Bluetooth Base UUID to guarantee hardware compatibility
    return '${hexStr.substring(0, 8)}-0000-1000-8000-00805f9b34fb';
  }

  // Format device name for fallback mode
  static String formatDeviceName(String rollNumber, String name) {
    final shortName = name.split(' ').first;
    final deviceName = 'ATT_${rollNumber}_$shortName';
    return deviceName.length > 20 ? deviceName.substring(0, 20) : deviceName;
  }
}
