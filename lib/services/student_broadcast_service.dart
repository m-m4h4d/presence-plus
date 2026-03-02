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
  /// - rollNumber: Student's roll number
  /// - name: Student's name
  /// - deviceName: Student's Bluetooth device name (from profile)
  /// 
  /// Strategy:
  /// 1. Try with UUID + device name
  /// 2. If fails, try with UUID + truncated roll number (last 4 digits)
  /// 3. If fails, try without UUID + device name
  Future<bool> startBroadcasting({
    required String rollNumber,
    required String name,
    String? deviceName,
  }) async {
    try {
      // Check if already advertising
      if (_isAdvertising) {
        print('Already advertising');
        return true;
      }

      print('Starting BLE advertising...');
      print('Student: $name');
      print('Roll Number: $rollNumber');
      print('Device Name: ${deviceName ?? "Not provided"}');

      // Strategy 1: Try with UUID + device name (if provided)
      if (deviceName?.isNotEmpty == true) {
        print('Attempt 1: UUID + Device Name');
        if (await _tryAdvertise(
          uuid: BluetoothConstants.attendanceServiceUuid,
          localName: deviceName!,
        )) {
          print('✅ Broadcasting with UUID + Device Name: $deviceName');
          return true;
        }
      }

      // Strategy 2: Try with UUID + truncated roll number (last 4 digits)
      final shortRollNumber = rollNumber.length > 4 
          ? rollNumber.substring(rollNumber.length - 4)
          : rollNumber;
      
      print('Attempt 2: UUID + Truncated Roll Number');
      if (await _tryAdvertise(
        uuid: BluetoothConstants.attendanceServiceUuid,
        localName: shortRollNumber,
      )) {
        print('✅ Broadcasting with UUID + Roll Number: $shortRollNumber');
        return true;
      }

      // Strategy 3: Try without UUID + device name (if provided)
      if (deviceName?.isNotEmpty == true) {
        print('Attempt 3: No UUID + Device Name');
        if (await _tryAdvertise(
          uuid: null,
          localName: deviceName!,
        )) {
          print('✅ Broadcasting without UUID, Device Name: $deviceName');
          return true;
        }
      }

      // Strategy 4: Last resort - no UUID + truncated roll number
      print('Attempt 4: No UUID + Truncated Roll Number');
      if (await _tryAdvertise(
        uuid: null,
        localName: shortRollNumber,
      )) {
        print('✅ Broadcasting without UUID, Roll Number: $shortRollNumber');
        return true;
      }

      print('❌ All advertising strategies failed');
      return false;
    } catch (e) {
      print('❌ Error starting BLE advertising: $e');
      _isAdvertising = false;
      return false;
    }
  }

  /// Try to advertise with given parameters
  Future<bool> _tryAdvertise({
    String? uuid,
    required String localName,
  }) async {
    try {
      // IMPORTANT: Stop and wait longer to ensure cleanup
      try {
        await _peripheral.stop();
        await Future.delayed(const Duration(milliseconds: 1000)); // Longer wait
      } catch (e) {
        // Ignore stop errors
      }

      print('  UUID: ${uuid ?? "None"}');
      print('  Name: $localName (${localName.length} chars)');

      // Create advertise data
      final advertiseData = AdvertiseData(
        serviceUuid: uuid,
        localName: localName,
        includeDeviceName: false,
      );

      // Try different power modes for compatibility
      final advertiseSettings = AdvertiseSettings(
        advertiseMode: AdvertiseMode.advertiseModeLowPower,
        txPowerLevel: AdvertiseTxPower.advertiseTxPowerUltraLow, // Ultra low for maximum compatibility
        connectable: false,
      );

      // Start advertising
      await _peripheral.start(
        advertiseData: advertiseData,
        advertiseSettings: advertiseSettings,
      );

      // Wait longer to verify success
      await Future.delayed(const Duration(milliseconds: 1000));

      // Check if actually advertising
      final isAdvertising = await _peripheral.isAdvertising;
      if (!isAdvertising) {
        print('  ❌ Not advertising after start');
        return false;
      }

      _isAdvertising = true;
      print('  ✅ Success!');
      return true;
    } catch (e) {
      print('  ❌ Failed: $e');
      _isAdvertising = false;
      return false;
    }
  }

  /// Stop broadcasting
  Future<void> stopBroadcasting() async {
    try {
      if (_isAdvertising) {
        await _peripheral.stop();
        // Wait to ensure complete cleanup
        await Future.delayed(const Duration(milliseconds: 1000));
        _isAdvertising = false;
        print('🛑 BLE advertising stopped');
      }
    } catch (e) {
      print('Error stopping BLE advertising: $e');
      _isAdvertising = false;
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
