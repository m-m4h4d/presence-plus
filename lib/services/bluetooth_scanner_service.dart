import 'package:flutter_blue_plus/flutter_blue_plus.dart';


class BluetoothScannerService {
  Stream<List<ScanResult>> scanResults() {
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));
    return FlutterBluePlus.scanResults;
  }
}