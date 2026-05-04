import 'package:flutter/services.dart';

class BleAdvertiserChannel {
  static const MethodChannel _channel = MethodChannel('ble_advertiser');

  static Future<void> startAdvertising(String studentId) async {
    await _channel.invokeMethod('startAdvertising', {'studentId': studentId});
  }

  static Future<void> stopAdvertising() async {
    await _channel.invokeMethod('stopAdvertising');
  }
}
