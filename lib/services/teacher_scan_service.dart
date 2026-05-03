import 'dart:async';
import 'dart:convert';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../constants/bluetooth_constants.dart';

/// Model for detected student
class DetectedStudent {
  final String rollNumber;
  final String name;
  final String deviceId;
  final int rssi;
  final DateTime lastSeen;

  DetectedStudent({
    required this.rollNumber,
    required this.name,
    required this.deviceId,
    required this.rssi,
    required this.lastSeen,
  });
}

/// Service for teachers to scan for broadcasting students
/// Uses flutter_blue_plus package for central/scanner role
class TeacherScanService {
  StreamSubscription? _scanSubscription;
  Timer? _restartTimer;
  bool _isScanning = false;

  final Map<String, DetectedStudent> _detectedStudents = {};
  final StreamController<Map<String, DetectedStudent>> _studentsController =
      StreamController<Map<String, DetectedStudent>>.broadcast();

  bool get isScanning => _isScanning;
  Stream<Map<String, DetectedStudent>> get studentsStream => _studentsController.stream;
  Map<String, DetectedStudent> get detectedStudents => Map.unmodifiable(_detectedStudents);

  /// Request necessary permissions for BLE scanning
  Future<bool> requestPermissions() async {
    final permissions = [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ];

    Map<Permission, PermissionStatus> statuses = {};
    for (var permission in permissions) {
      statuses[permission] = await permission.request();
    }

    bool allGranted = statuses.values.every((status) => status.isGranted);
    
    if (!allGranted) {
      print('❌ Not all Bluetooth permissions granted');
      return false;
    }

    return true;
  }

  /// Check if Bluetooth is enabled
  Future<bool> isBluetoothEnabled() async {
    try {
      final state = await FlutterBluePlus.adapterState.first;
      return state == BluetoothAdapterState.on;
    } catch (e) {
      print('Error checking Bluetooth state: $e');
      return false;
    }
  }

  /// Check if location services are enabled (required on Android)
  Future<bool> isLocationEnabled() async {
    return await Permission.location.serviceStatus.isEnabled;
  }

  /// Start scanning for student devices
  /// 
  /// This will scan for all devices, but only log ones that broadcast
  /// a Service UUID matching one of the expected UUIDs.
  Future<bool> startScanning(List<String> expectedUuids) async {
    try {
      if (_isScanning) {
        print('Already scanning');
        return true;
      }

      // Check Bluetooth state
      if (!await isBluetoothEnabled()) {
        print('❌ Bluetooth is not enabled');
        return false;
      }

      // Check location services (Android requirement)
      if (!await isLocationEnabled()) {
        print('⚠️ Location services not enabled - scanning may fail on Android');
      }

      _detectedStudents.clear();
      _isScanning = true;
      
      final targetUuids = expectedUuids.map((u) => u.toUpperCase()).toSet();

      print('🔍 Starting BLE scan for ${targetUuids.length} expected students...');

      // Start scan without UUID filter at the hardware level, we filter in Dart
      await FlutterBluePlus.startScan(
        timeout: Duration(seconds: BluetoothConstants.scanTimeoutSeconds),
        androidUsesFineLocation: true,
      );

      // Listen to scan results
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (var result in results) {
          final deviceId = result.device.remoteId.toString();
          String? matchedStudentUuid;
          
          // 1. Check iOS strategy: Service UUIDs
          for (var advertisedUuid in result.advertisementData.serviceUuids) {
            final advertisedStr = advertisedUuid.toString().toUpperCase();
            if (targetUuids.contains(advertisedStr)) {
               matchedStudentUuid = advertisedStr;
               break;
            }
          }
          
          // 2. Check Android strategy: Manufacturer Data (ID: 0xFFFF)
          if (matchedStudentUuid == null && result.advertisementData.manufacturerData.containsKey(0xFFFF)) {
            try {
              final bytes = result.advertisementData.manufacturerData[0xFFFF]!;
              final String broadcastedRollNumber = utf8.decode(bytes);
              // Generate UUID to match teacher's expected list
              final generatedUuid = BluetoothConstants.generateStudentUuid(broadcastedRollNumber).toUpperCase();
              if (targetUuids.contains(generatedUuid)) {
                matchedStudentUuid = generatedUuid;
              }
            } catch (e) {
              // Failed to decode, ignore
            }
          }
          
          if (matchedStudentUuid != null) {
             print('📱 Matched Student: $matchedStudentUuid (ID: $deviceId, RSSI: ${result.rssi})');
             
             final student = DetectedStudent(
               rollNumber: matchedStudentUuid, 
               name: "Student",
               deviceId: deviceId,
               rssi: result.rssi,
               lastSeen: DateTime.now(),
             );
             
             _detectedStudents[deviceId] = student;
          }
        }
        _studentsController.add(Map.from(_detectedStudents));
      });

      // Setup automatic restart every 45 seconds to clear Bluetooth cache
      _setupAutoRestart(expectedUuids);

      print('✅ BLE scan started successfully');
      return true;
    } catch (e) {
      print('❌ Error starting BLE scan: $e');
      _isScanning = false;
      return false;
    }
  }

  /// Setup automatic scan restart every 45 seconds
  /// This clears the Bluetooth cache and improves reliability on low-end devices
  void _setupAutoRestart(List<String> expectedUuids) {
    _restartTimer?.cancel();
    _restartTimer = Timer.periodic(
      Duration(seconds: BluetoothConstants.scanRestartIntervalSeconds),
      (timer) async {
        if (_isScanning) {
          print('🔄 Restarting scan to clear Bluetooth cache...');
          await _restartScan(expectedUuids);
        }
      },
    );
  }

  /// Restart the scan (internal method)
  Future<void> _restartScan(List<String> expectedUuids) async {
    try {
      await FlutterBluePlus.stopScan();
      await Future.delayed(const Duration(milliseconds: 500));
      
      await FlutterBluePlus.startScan(
        timeout: Duration(seconds: BluetoothConstants.scanTimeoutSeconds),
        androidUsesFineLocation: true,
      );
      
      print('✅ Scan restarted');
    } catch (e) {
      print('Error restarting scan: $e');
    }
  }

  /// Stop scanning
  Future<void> stopScanning() async {
    try {
      _restartTimer?.cancel();
      await _scanSubscription?.cancel();
      await FlutterBluePlus.stopScan();
      _isScanning = false;
      print('🛑 BLE scan stopped');
    } catch (e) {
      print('Error stopping scan: $e');
    }
  }

  /// Clear detected students
  void clearDetectedStudents() {
    _detectedStudents.clear();
    _studentsController.add(Map.from(_detectedStudents));
  }

  /// Dispose resources
  void dispose() {
    stopScanning();
    _studentsController.close();
  }
}
