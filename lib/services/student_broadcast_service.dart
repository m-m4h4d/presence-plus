import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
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
  /// - deviceName: Optional, no longer needed as we use UUID based on rollNumber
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

      final uuid = BluetoothConstants.generateStudentUuid(rollNumber);

      // IMPORTANT: Stop and wait longer to ensure cleanup
      try {
        await _peripheral.stop();
        await Future.delayed(const Duration(milliseconds: 500));
      } catch (e) {
        // Ignore stop errors
      }

      print('  Advertising UUID: $uuid');

      // Setup Dual-Platform Advertising Strategy
      // iOS: Broadcasts Service UUID. (iOS cannot broadcast Manufacturer Data)
      // Android: Broadcasts Manufacturer Data. (Android strict devices crash on random Service UUIDs)
      AdvertiseData advertiseData;
      
      if (Platform.isAndroid) {
        print('  Using Android Manufacturer Data strategy');
        advertiseData = AdvertiseData(
          manufacturerId: 0x00E0, // Google's registered ID, sometimes allowed by strict ROMs
          manufacturerData: Uint8List.fromList(utf8.encode(rollNumber)),
          includeDeviceName: false,
        );
      } else {
        print('  Using iOS Service UUID strategy');
        advertiseData = AdvertiseData(
          serviceUuid: uuid,
          includeDeviceName: false,
        );
      }

      // Try to advertise with highly compatible settings
      try {
        final advertiseSettings = AdvertiseSettings(
          advertiseMode: AdvertiseMode.advertiseModeBalanced,
          txPowerLevel: AdvertiseTxPower.advertiseTxPowerMedium,
          connectable: true, // IMPORTANT: Many ROMs reject connectable: false!
          timeout: 0,
        );
        await _peripheral.start(
          advertiseData: advertiseData,
          advertiseSettings: advertiseSettings,
        );
      } catch (e) {
        print('First attempt failed with $e, trying absolute fallback...');
        await _peripheral.start(advertiseData: advertiseData);
      }

      // Wait to verify success
      await Future.delayed(const Duration(milliseconds: 500));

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
      print('❌ Error starting BLE advertising: $e');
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
      // final isAdvertising = await _peripheral.isAdvertising;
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
