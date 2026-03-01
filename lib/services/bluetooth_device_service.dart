import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class BluetoothDeviceService {
  static const platform = MethodChannel('com.example.bluetooth_attendance/bluetooth');

  /// Get the device's Bluetooth MAC address
  /// Returns null if unable to retrieve
  Future<String?> getDeviceBluetoothMac() async {
    try {
      // Request necessary permissions
      await _requestPermissions();

      // Check if Bluetooth is available
      final isAvailable = await FlutterBluePlus.isAvailable;
      if (!isAvailable) {
        throw Exception('Bluetooth is not available on this device');
      }

      // Try to get MAC from platform channel (Android native code)
      try {
        final String? mac = await platform.invokeMethod('getBluetoothMac');
        if (mac != null && mac.isNotEmpty && mac != '02:00:00:00:00:00') {
          return _formatMacAddress(mac);
        }
      } catch (e) {
        // Platform channel not implemented or failed
        print('Platform channel failed: $e');
      }

      // Fallback: Return null and let user enter manually
      return null;
    } catch (e) {
      print('Error getting Bluetooth MAC: $e');
      return null;
    }
  }

  Future<void> _requestPermissions() async {
    // Request Bluetooth permissions
    final permissions = [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ];

    for (var permission in permissions) {
      if (await permission.isDenied) {
        await permission.request();
      }
    }
  }

  String _formatMacAddress(String mac) {
    // Remove any existing separators
    String cleaned = mac.replaceAll(RegExp(r'[:-]'), '');
    
    // Add colons every 2 characters
    if (cleaned.length == 12) {
      return cleaned
          .toUpperCase()
          .replaceAllMapped(RegExp(r'.{2}'), (match) => '${match.group(0)}:')
          .substring(0, 17); // Remove trailing colon
    }
    
    return mac.toUpperCase();
  }

  /// Check if Bluetooth is enabled
  Future<bool> isBluetoothEnabled() async {
    try {
      final adapterState = await FlutterBluePlus.adapterState.first;
      return adapterState == BluetoothAdapterState.on;
    } catch (e) {
      return false;
    }
  }

  /// Turn on Bluetooth (requires user interaction on most platforms)
  Future<void> enableBluetooth() async {
    try {
      await FlutterBluePlus.turnOn();
    } catch (e) {
      throw Exception('Please enable Bluetooth manually in Settings');
    }
  }
}
