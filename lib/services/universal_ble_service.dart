import 'package:universal_ble/universal_ble.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class UniversalBleService {
  static const int manufacturerId = 0xFFFF;
  static const MethodChannel _advertiserChannel = MethodChannel(
    'ble_advertiser',
  );

  // Convert student ID to hash (4 bytes) for BLE advertising
  static Uint8List encodeStudentId(String studentId) {
    final hash = studentId.hashCode;
    return Uint8List.fromList([
      (hash >> 24) & 0xFF,
      (hash >> 16) & 0xFF,
      (hash >> 8) & 0xFF,
      hash & 0xFF,
    ]);
  }

  // Convert bytes back to hash value
  static int decodeStudentHash(List<int> bytes) {
    if (bytes.length != 4) {
      throw Exception('Invalid hash data length: ${bytes.length}');
    }
    return (bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3];
  }

  // Check if student ID matches the hash
  static bool matchesHash(String studentId, int hash) {
    return studentId.hashCode == hash;
  }

  // Check if BLE is available
  static Future<AvailabilityState> getBluetoothAvailability() async {
    return await UniversalBle.getBluetoothAvailabilityState();
  }

  // Enable Bluetooth (Android only)
  static Future<void> enableBluetooth() async {
    await UniversalBle.enableBluetooth();
  }

  // Start BLE advertising (uses native implementation)
  static Future<bool> startAdvertising(String studentId) async {
    try {
      final result = await _advertiserChannel.invokeMethod('startAdvertising', {
        'studentId': studentId,
      });
      return result == true;
    } on PlatformException catch (e) {
      debugPrint('Error starting BLE advertising: ${e.message}');
      throw Exception('Failed to start advertising: ${e.message}');
    }
  }

  // Stop BLE advertising
  static Future<bool> stopAdvertising() async {
    try {
      final result = await _advertiserChannel.invokeMethod('stopAdvertising');
      return result == true;
    } on PlatformException catch (e) {
      debugPrint('Error stopping BLE advertising: ${e.message}');
      return false;
    }
  }
}
