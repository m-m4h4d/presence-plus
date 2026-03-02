import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:permission_handler/permission_handler.dart';
import '../constants/bluetooth_constants.dart';

/// Service for students to broadcast their presence via BLE advertising
/// Uses flutter_ble_peripheral package for peripheral/broadcaster role
class StudentBroadcastService {
  final FlutterBlePeripheral _peripheral = FlutterBlePeripheral();
  bool _isAdvertising = false;

  bool get isAdvertising => _isAdvertising;

  /// Request necessary permissions for BLE advertising
  Future<bool> requestPermissions() async {
    final permissions = [
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.location,
    ];

    Map<Permission, PermissionStatus> statuses = {};
    for (var permission in permissions) {
      statuses[permission] = await permission.request();
    }

    return statuses.values.every((status) => status.isGranted);
  }

  /// Start broadcasting student presence
  /// 
  /// Parameters:
  /// - rollNumber: Student's roll number (will be used as device name)
  /// - name: Student's name (not used in advertising to save packet space)
  /// 
  /// The device will advertise with:
  /// - Service UUID (16 bytes)
  /// - Roll Number as localName (typically 6 bytes)
  /// - Total: ~24 bytes (well within 31-byte BLE limit)
  Future<bool> startBroadcasting({
    required String rollNumber,
    required String name,
  }) async {
    try {
      // Check if already advertising
      if (_isAdvertising) {
        print('Already advertising');
        return true;
      }

      // Use ONLY roll number to stay within 31-byte BLE packet limit
      // BYTE MATH (for OPPO/Nokia strict enforcement):
      // - Flags: 3 bytes
      // - 16-bit Service UUID: 4 bytes (2 for UUID + 2 header)
      // - Local Name (6 digits): 8 bytes (6 for text + 2 header)
      // - TX Power: 3 bytes (may be auto-added by Android)
      // TOTAL: ~18 bytes (well within 31-byte limit!)
      // Note: TX Power cannot be disabled in flutter_ble_peripheral package
      final deviceName = BluetoothConstants.formatDeviceName(rollNumber, name);
      
      print('Starting BLE advertising...');
      print('Service UUID (16-bit): ${BluetoothConstants.attendanceServiceUuid}');
      print('Device Name (Roll No): $deviceName');
      print('Packet size: Flags(3) + UUID(4) + Name(8) + TxPower(3) = ~18 bytes');

      // Create advertise data with MINIMAL settings to stay within packet limit
      final advertiseData = AdvertiseData(
        serviceUuid: BluetoothConstants.attendanceServiceUuid,
        localName: deviceName, // Only roll number (6 digits)
        includeDeviceName: false, // Don't include system device name
      );

      // Create advertise settings for better compatibility
      final advertiseSettings = AdvertiseSettings(
        advertiseMode: AdvertiseMode.advertiseModeBalanced,
        txPowerLevel: AdvertiseTxPower.advertiseTxPowerMedium,
        connectable: false, // Non-connectable for attendance (saves space)
      );

      // Start advertising with minimal settings
      await _peripheral.start(
        advertiseData: advertiseData,
        advertiseSettings: advertiseSettings,
      );
      
      _isAdvertising = true;
      print('✅ BLE advertising started successfully');
      print('Broadcasting Roll Number: $deviceName');
      return true;
    } catch (e) {
      print('❌ Error starting BLE advertising: $e');
      _isAdvertising = false;
      
      // Check if error is due to packet size
      if (e.toString().contains('18') || e.toString().contains('UNDOCUMENTED')) {
        print('⚠️ Error 18: Advertising packet too large or device unsupported');
        print('This can happen if:');
        print('1. Roll number is too long (should be < 7 characters)');
        print('2. Device does not support BLE advertising');
        print('3. Android 12+ packet size restrictions');
      }
      
      return false;
    }
  }

  /// Stop broadcasting
  Future<void> stopBroadcasting() async {
    try {
      if (_isAdvertising) {
        await _peripheral.stop();
        _isAdvertising = false;
        print('🛑 BLE advertising stopped');
      }
    } catch (e) {
      print('Error stopping BLE advertising: $e');
    }
  }

  /// Check if device supports BLE peripheral mode
  Future<bool> isSupported() async {
    try {
      // Try to check advertising state
      final isAdvertising = await _peripheral.isAdvertising;
      return true;
    } catch (e) {
      print('BLE peripheral mode not supported: $e');
      return false;
    }
  }

  /// Dispose resources
  void dispose() {
    stopBroadcasting();
  }
}
