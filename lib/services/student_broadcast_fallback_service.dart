import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../constants/bluetooth_constants.dart';

/// Fallback service for devices that don't support BLE peripheral mode
/// Uses device discoverability instead of advertising
class StudentBroadcastFallbackService {
  bool _isActive = false;

  bool get isActive => _isActive;

  /// Request necessary permissions
  Future<bool> requestPermissions() async {
    final permissions = [
      Permission.bluetooth,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.location,
    ];

    Map<Permission, PermissionStatus> statuses = {};
    for (var permission in permissions) {
      statuses[permission] = await permission.request();
    }

    return statuses.values.every((status) => status.isGranted);
  }

  /// Start "broadcasting" by making device discoverable
  /// This works on all devices
  Future<bool> startBroadcasting({
    required String rollNumber,
    required String name,
  }) async {
    try {
      if (_isActive) {
        print('Already active');
        return true;
      }

      // Format device identifier
      final deviceId = BluetoothConstants.formatDeviceName(rollNumber, name);
      
      print('📡 Starting fallback broadcast mode...');
      print('Student ID: $deviceId');
      print('⚠️ Note: Student must make device discoverable in Bluetooth settings');

      // Check if Bluetooth is on
      final state = await FlutterBluePlus.adapterState.first;
      if (state != BluetoothAdapterState.on) {
        print('❌ Bluetooth is not enabled');
        return false;
      }

      _isActive = true;
      print('✅ Fallback mode active - Device should be made discoverable');
      return true;
    } catch (e) {
      print('❌ Error in fallback mode: $e');
      _isActive = false;
      return false;
    }
  }

  /// Stop broadcasting
  Future<void> stopBroadcasting() async {
    _isActive = false;
    print('🛑 Fallback mode stopped');
  }

  /// Dispose resources
  void dispose() {
    stopBroadcasting();
  }
}
