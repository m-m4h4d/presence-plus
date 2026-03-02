import 'dart:async';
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
  /// This will:
  /// 1. Scan for ALL nearby Bluetooth devices (no UUID filter for compatibility)
  /// 2. Match devices by name pattern or known device IDs
  /// 3. Parse student info from device names
  /// 4. Automatically restart scan every 45 seconds to clear cache
  Future<bool> startScanning({bool useUuidFilter = true}) async {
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

      print('🔍 Starting BLE scan...');
      if (useUuidFilter) {
        print('Filtering by UUID (16-bit): ${BluetoothConstants.attendanceServiceUuid}');
      } else {
        print('Scanning ALL devices (no UUID filter for compatibility)');
      }

      // Start scan with or without UUID filter
      if (useUuidFilter) {
        await FlutterBluePlus.startScan(
          withServices: [Guid(BluetoothConstants.attendanceServiceUuid)],
          timeout: Duration(seconds: BluetoothConstants.scanTimeoutSeconds),
          androidUsesFineLocation: true,
        );
      } else {
        // Scan without UUID filter for devices that don't support advertising
        await FlutterBluePlus.startScan(
          timeout: Duration(seconds: BluetoothConstants.scanTimeoutSeconds),
          androidUsesFineLocation: true,
        );
      }

      // Listen to scan results
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (var result in results) {
          _processScannedDevice(result);
        }
        _studentsController.add(Map.from(_detectedStudents));
      });

      // Setup automatic restart every 45 seconds to clear Bluetooth cache
      _setupAutoRestart(useUuidFilter);

      print('✅ BLE scan started successfully');
      return true;
    } catch (e) {
      print('❌ Error starting BLE scan: $e');
      _isScanning = false;
      return false;
    }
  }

  /// Process a scanned device
  void _processScannedDevice(ScanResult result) {
    final deviceId = result.device.remoteId.toString();
    
    // Get device name from advertisement data
    String deviceName = result.advertisementData.advName;
    
    // If advName is empty, try localName
    if (deviceName.isEmpty) {
      deviceName = result.advertisementData.localName;
    }
    
    // If still empty, try platform name
    if (deviceName.isEmpty) {
      deviceName = result.device.platformName;
    }

    // Log ALL detected devices with full details
    print('📱 Detected device: $deviceName (ID: $deviceId, RSSI: ${result.rssi})');
    print('   advName: "${result.advertisementData.advName}"');
    print('   localName: "${result.advertisementData.localName}"');
    print('   platformName: "${result.device.platformName}"');
    print('   serviceUuids: ${result.advertisementData.serviceUuids}');
    print('   manufacturerData: ${result.advertisementData.manufacturerData}');

    // Parse device name - now it's just the roll number
    final parsed = BluetoothConstants.parseDeviceName(deviceName);
    
    if (parsed != null && parsed['rollNumber']!.isNotEmpty) {
      final rollNumber = parsed['rollNumber']!;
      
      // Create student entry with roll number
      // Name will be looked up from enrolled students list
      final student = DetectedStudent(
        rollNumber: rollNumber,
        name: rollNumber, // Placeholder, will be matched with enrolled students
        deviceId: deviceId,
        rssi: result.rssi,
        lastSeen: DateTime.now(),
      );

      _detectedStudents[deviceId] = student;
      print('✅ Student detected: Roll No: $rollNumber');
    } else {
      // Log devices that don't match our format
      if (deviceName.isNotEmpty && deviceName.length <= 20) {
        // Could be a student device, log it
        print('⚠️ Possible student device: $deviceName (doesn\'t match expected format)');
        
        // Still add it to detected devices for manual matching
        final student = DetectedStudent(
          rollNumber: deviceName, // Use device name as identifier
          name: deviceName,
          deviceId: deviceId,
          rssi: result.rssi,
          lastSeen: DateTime.now(),
        );
        _detectedStudents[deviceId] = student;
      }
    }
  }

  /// Setup automatic scan restart every 45 seconds
  /// This clears the Bluetooth cache and improves reliability on low-end devices
  void _setupAutoRestart([bool useUuidFilter = true]) {
    _restartTimer?.cancel();
    _restartTimer = Timer.periodic(
      Duration(seconds: BluetoothConstants.scanRestartIntervalSeconds),
      (timer) async {
        if (_isScanning) {
          print('🔄 Restarting scan to clear Bluetooth cache...');
          await _restartScan(useUuidFilter);
        }
      },
    );
  }

  /// Restart the scan (internal method)
  Future<void> _restartScan([bool useUuidFilter = true]) async {
    try {
      await FlutterBluePlus.stopScan();
      await Future.delayed(const Duration(milliseconds: 500));
      
      if (useUuidFilter) {
        await FlutterBluePlus.startScan(
          withServices: [Guid(BluetoothConstants.attendanceServiceUuid)],
          timeout: Duration(seconds: BluetoothConstants.scanTimeoutSeconds),
          androidUsesFineLocation: true,
        );
      } else {
        await FlutterBluePlus.startScan(
          timeout: Duration(seconds: BluetoothConstants.scanTimeoutSeconds),
          androidUsesFineLocation: true,
        );
      }
      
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
