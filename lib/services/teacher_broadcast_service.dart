import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart'
    show FlutterBluePlus, BluetoothAdapterState;
import 'package:permission_handler/permission_handler.dart';

class TeacherBroadcastService {
  bool _isAdvertising = false;
  final FlutterBlePeripheral _blePeripheral = FlutterBlePeripheral();

  bool get isAdvertising => _isAdvertising;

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

  Future<bool> isBluetoothEnabled() async {
    try {
      if (Platform.isAndroid) {
        final state = await FlutterBluePlus.adapterState.first;
        if (state != BluetoothAdapterState.on) {
          await FlutterBluePlus.turnOn();
          await Future.delayed(const Duration(seconds: 2));
          return await FlutterBluePlus.adapterState.first ==
              BluetoothAdapterState.on;
        }
      }
      return true;
    } catch (e) {
      debugPrint('Error checking Bluetooth state: $e');
      return false;
    }
  }

  /// Returns the current Bluetooth adapter name of this device.
  /// This is what will be broadcast as the device name in the BLE advertisement.
  Future<String> getAdapterName() async {
    try {
      final name = await FlutterBluePlus.adapterName;
      debugPrint('Teacher: Bluetooth adapter name = "$name"');
      return name;
    } catch (e) {
      debugPrint('Teacher: Could not read adapter name: $e');
      return 'Unknown';
    }
  }

  /// Starts BLE broadcasting using the device's Bluetooth name.
  /// The [sessionUuid] is passed for logging; the actual beacon is the device name.
  Future<bool> startBroadcasting(String sessionUuid) async {
    try {
      if (_isAdvertising) return true;

      debugPrint('Teacher: Starting BLE advertising for session $sessionUuid');

      if (!await isBluetoothEnabled()) {
        debugPrint('Bluetooth is off');
        return false;
      }

      // Stop any existing advertisement first
      try {
        await _blePeripheral.stop();
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 500));

      // Broadcast with device name included.
      // connectable: true is CRITICAL — it triggers the BLE scan response
      // which is what carries the device name to the scanning device.
      final advertiseData = AdvertiseData(
        includeDeviceName: true,
      );

      final advertiseSettings = AdvertiseSettings(
        advertiseMode: AdvertiseMode.advertiseModeBalanced,
        txPowerLevel: AdvertiseTxPower.advertiseTxPowerMedium,
        connectable: true, // MUST be true for device name to appear in scan
        timeout: 0, // advertise indefinitely
      );

      await _blePeripheral.start(
        advertiseData: advertiseData,
        advertiseSettings: advertiseSettings,
      );

      _isAdvertising = true;
      debugPrint('Teacher: Successfully broadcasting BLE with device name');
      return true;
    } catch (e) {
      debugPrint('Teacher: Error starting BLE advertising: $e');
      _isAdvertising = false;
      return false;
    }
  }

  Future<void> stopBroadcasting() async {
    try {
      if (_isAdvertising) {
        await _blePeripheral.stop();
        await Future.delayed(const Duration(milliseconds: 500));
        _isAdvertising = false;
        debugPrint('Teacher: BLE advertising stopped');
      }
    } catch (e) {
      debugPrint('Teacher: Error stopping BLE advertising: $e');
      _isAdvertising = false;
    }
  }

  void dispose() {
    stopBroadcasting();
  }
}
