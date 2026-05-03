import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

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

  /// Start scanning for the specific class session UUID.
  /// Calls [onFound] exactly once when the teacher's signal is detected.
  Future<bool> startScanning({
    required String sessionUuid,
    required Function() onFound,
  }) async {
    if (_isScanning) return true;

    try {
      if (!await isBluetoothEnabled()) {
        debugPrint('StudentScan: Bluetooth is off');
        return false;
      }

      debugPrint('StudentScan: Starting scan for session UUID: $sessionUuid');
      _isScanning = true;

      // Stop any existing scans
      if (FlutterBluePlus.isScanningNow) {
        await FlutterBluePlus.stopScan();
      }

      final String shortId = sessionUuid.replaceAll('-', '').substring(0, 16);
      final List<int> targetBytes = shortId.codeUnits;

      // Listen to scan results
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (ScanResult r in results) {
          final mData = r.advertisementData.manufacturerData;
          if (mData.isNotEmpty) {
            debugPrint('📡 Manufacturer Data from ${r.device.remoteId}: $mData');
          }
          
          if (mData.containsKey(0x1234)) {
            final List<int> bytes = mData[0x1234]!;
            if (bytes.length >= 16) {
              bool match = true;
              for (int i = 0; i < 16; i++) {
                if (bytes[i] != targetBytes[i]) {
                  match = false;
                  break;
                }
              }
              
              if (match) {
                debugPrint('✅ StudentScan: Found Teacher Session via Manufacturer Data!');
                stopScanning();
                onFound();
                break;
              }
            }
          }
        }
      });

      // Start the scan without a timeout here (we will handle timeout in the UI)
      await FlutterBluePlus.startScan();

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
        await FlutterBluePlus.stopScan();
        await _scanSubscription?.cancel();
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
