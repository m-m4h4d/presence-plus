import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:typed_data';

class TeacherBroadcastService {
  final FlutterBlePeripheral _peripheral = FlutterBlePeripheral();
  bool _isAdvertising = false;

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
          return await FlutterBluePlus.adapterState.first == BluetoothAdapterState.on;
        }
      }
      return true;
    } catch (e) {
      debugPrint('Error checking Bluetooth state: $e');
      return false;
    }
  }

  Future<bool> startBroadcasting(String sessionUuid) async {
    try {
      if (_isAdvertising) return true;

      debugPrint('Teacher: Starting BLE advertising for session $sessionUuid');

      if (!await isBluetoothEnabled()) {
        debugPrint('Bluetooth is off');
        return false;
      }

      try {
        await _peripheral.stop();
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 500));

      final String shortId = sessionUuid.replaceAll('-', '').substring(0, 16);
      final advertiseData = AdvertiseData(
        manufacturerId: 0x1234,
        manufacturerData: Uint8List.fromList(shortId.codeUnits),
        includeDeviceName: false,
      );

      final advertiseSettings = AdvertiseSettings(
        advertiseMode: AdvertiseMode.advertiseModeLowLatency,
        txPowerLevel: AdvertiseTxPower.advertiseTxPowerHigh,
        connectable: false,
        timeout: 0,
      );

      await _peripheral.start(
        advertiseData: advertiseData,
        advertiseSettings: advertiseSettings,
      );

      _isAdvertising = true;
      debugPrint('Teacher: Successfully broadcasting session UUID');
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
        await _peripheral.stop();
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
