import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class StudentScanService {
  StreamSubscription<List<ScanResult>>? _scanSubscription;
  bool _isScanning = false;

  bool get isScanning => _isScanning;

  Future<bool> requestPermissions() async {
    List<Permission> permissions = [
      Permission.location,
    ];

    if (Platform.isAndroid) {
      permissions.addAll([
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ]);
    }

    Map<Permission, PermissionStatus> statuses = {};
    for (var permission in permissions) {
      statuses[permission] = await permission.request();
    }

    return statuses.values.every((status) => status.isGranted);
  }

  Future<bool> isBluetoothEnabled() async {
    try {
      final state = await FlutterBluePlus.adapterState.first;
      return state == BluetoothAdapterState.on;
    } catch (e) {
      debugPrint('Error checking Bluetooth state: $e');
      return false;
    }
  }

  /// Scans for the teacher's device by matching the [teacherDeviceName]
  /// stored in Firebase against the advertised BLE device name.
  Future<bool> startScanning({
    required String sessionUuid,
    required String teacherDeviceName,
    required Function() onFound,
  }) async {
    if (_isScanning) return true;

    try {
      if (!await isBluetoothEnabled()) {
        debugPrint('StudentScan: Bluetooth is off');
        return false;
      }

      debugPrint(
          'StudentScan: Starting scan. Looking for device named: "$teacherDeviceName"');
      _isScanning = true;

      // Stop any existing scan first
      if (FlutterBluePlus.isScanningNow) {
        await FlutterBluePlus.stopScan();
        await Future.delayed(const Duration(milliseconds: 300));
      }

      // Subscribe BEFORE starting scan to avoid missing early results
      _scanSubscription =
          FlutterBluePlus.scanResults.listen((List<ScanResult> results) {
        for (final result in results) {
          // Read device name from scan result (populated from scan response)
          final advName = result.advertisementData.advName.trim();
          final platformName = result.device.platformName.trim();

          // Use whichever name is non-empty
          final deviceName = advName.isNotEmpty ? advName : platformName;

          // Log every device so we can debug
          debugPrint(
              '📡 [${result.device.remoteId}] '
              'advName: "$advName" | platformName: "$platformName" | '
              'UUIDs: ${result.advertisementData.serviceUuids} | '
              'MfgData: ${result.advertisementData.manufacturerData}');

          // Match against the teacher's device name from Firebase
          if (deviceName.isNotEmpty &&
              deviceName.toLowerCase() ==
                  teacherDeviceName.trim().toLowerCase()) {
            debugPrint(
                '✅ StudentScan: Found Teacher device "$deviceName"! Marking attendance.');
            stopScanning();
            onFound();
            return;
          }
        }
      });

      // Start active scan (no timeout — UI layer handles the 30s timeout)
      await FlutterBluePlus.startScan(
        continuousUpdates: true,
      );

      return true;
    } catch (e) {
      debugPrint('StudentScan: Error starting scan: $e');
      _isScanning = false;
      return false;
    }
  }

  Future<void> stopScanning() async {
    if (_isScanning) {
      try {
        await _scanSubscription?.cancel();
        _scanSubscription = null;
        await FlutterBluePlus.stopScan();
        _isScanning = false;
        debugPrint('StudentScan: Stopped scanning');
      } catch (e) {
        debugPrint('StudentScan: Error stopping scan: $e');
      }
    }
  }

  void dispose() {
    stopScanning();
  }
}
