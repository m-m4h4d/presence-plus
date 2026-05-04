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
  /// Throws a [BleNotSupportedException] if the device hardware does not
  /// support BLE peripheral/advertise mode.
  Future<bool> startBroadcasting(String sessionUuid) async {
    try {
      if (_isAdvertising) return true;

      debugPrint('Teacher: Starting BLE advertising for session $sessionUuid');

      if (!await isBluetoothEnabled()) {
        debugPrint('Bluetooth is off');
        return false;
      }

      // ── Hardware support check ──────────────────────────────────────────
      // Not all Android phones support BLE peripheral (advertise) mode.
      // Budget chipsets (e.g. Snapdragon 460 in Oppo A53, Nokia 3.4) do NOT.
      // flutter_ble_peripheral will throw an unclear error without this check.
      final supported = await _blePeripheral.isSupported;
      if (!supported) {
        debugPrint('Teacher: ❌ This device does NOT support BLE advertising.');
        throw UnsupportedError(
          'Your device hardware does not support BLE broadcasting.\n'
          'The Teacher role requires a mid-range or higher phone.\n'
          '(e.g. Samsung S8+, Pixel 4+, or any Snapdragon 6xx/8xx device)',
        );
      }
      // ───────────────────────────────────────────────────────────────────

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
