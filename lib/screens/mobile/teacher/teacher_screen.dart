import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import '../../../models/student_device.dart';
import '../../../services/bluetooth_scanner_service.dart';
import '../../../services/database_service.dart';
import '../../../services/auth_service.dart';
import '../role_selection_screen.dart';
import 'manage_classes_screen.dart';

class TeacherScreen extends StatefulWidget {
  const TeacherScreen({super.key});

  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  final Map<String, StudentDevice> students = {};
  final Map<String, ScanResult> scanResults = {};
  final Map<String, DateTime> lastSeenTimes = {}; // Track when devices were last seen
  final scanner = BluetoothScannerService();
  bool isScanning = false;
  int presentCount = 0;

  Timer? _cleanupTimer; // Timer for continuous cleanup
  
  // Specific target devices for attendance
  final Set<String> targetDevices = {
    'C0:D2:DD:32:C9:FC'.toUpperCase(), // Mahad's S10e
  };
  
  final Set<String> targetDeviceNames = {
    'mahad\'s s10e',
    'bt8932f', // Add other known student devices here
  };

  @override
  void initState() {
    super.initState();
    // Don't auto-start scanning - user must tap refresh button
  }

  void _startScanning() async {
    // Request permissions first
    bool permissionsGranted = await _requestPermissions();
    if (!permissionsGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bluetooth permissions are required for attendance tracking'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() {
      isScanning = true;
      students.clear(); // Clear previous results
      scanResults.clear(); // Clear previous scan results
      lastSeenTimes.clear(); // Clear last seen times
    });

    // Start continuous cleanup timer - runs every 5 seconds during scanning
    _cleanupTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (isScanning) {
        _cleanupOldDevices();
        if (mounted) {
          setState(() {}); // Refresh UI to show removed devices
        }
      } else {
        timer.cancel(); // Stop timer when scanning stops
      }
    });
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🎯 Scanning for student devices...\nLooking for student devices'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 4),
        ),
      );
    }

    // Also try to get already connected/paired devices
    _addKnownDevices();
    
    try {
      // Start scanning for ALL Bluetooth devices (both BLE and Classic)
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 45), // Longer scan time
        androidUsesFineLocation: true,
        // Remove any filters to find ALL devices
      );

      // Listen to scan results
      FlutterBluePlus.scanResults.listen((results) {
        for (var result in results) {
          final id = result.device.remoteId.str;
          
          // Debug logging
          print('🔍 Scanning device: ID=$id, PlatformName="${result.device.platformName}", LocalName="${result.advertisementData.localName}", RSSI=${result.rssi}');
          
          // Try to get the best device name from multiple sources
          String deviceName = 'Unknown Device';
          
          // Priority 1: Platform name (most reliable)
          if (result.device.platformName.isNotEmpty) {
            deviceName = result.device.platformName;
          }
          // Priority 2: Advertisement local name
          else if (result.advertisementData.localName.isNotEmpty) {
            deviceName = result.advertisementData.localName;
          }
          // Priority 3: Check manufacturer data for custom names
          else if (result.advertisementData.manufacturerData.isNotEmpty) {
            deviceName = 'Bluetooth Device';
          }
          // Priority 4: Service UUIDs might indicate device type
          else if (result.advertisementData.serviceUuids.isNotEmpty) {
            deviceName = 'BLE Device';
          }
          // Fallback: Use partial ID
          else {
            deviceName = 'Device ${id.substring(0, 8)}';
          }
          
          scanResults[id] = result;
          lastSeenTimes[id] = DateTime.now(); // Update last seen time
          
          // Strict filtering: only show specific target devices
          bool shouldAddDevice = false;
          String normalizedId = id.toUpperCase();
          String normalizedDeviceName = deviceName.toLowerCase();
          String normalizedPlatformName = result.device.platformName.toLowerCase();
          String normalizedLocalName = result.advertisementData.localName.toLowerCase();
          
          // Check if device ID matches target devices
          if (targetDevices.contains(normalizedId)) {
            shouldAddDevice = true;
            print('✅ Target device found by ID: $deviceName ($id)');
          }
          // Check if device name matches target device names
          else if (targetDeviceNames.any((targetName) => 
              normalizedDeviceName.contains(targetName) ||
              normalizedPlatformName.contains(targetName) ||
              normalizedLocalName.contains(targetName))) {
            shouldAddDevice = true;
            print('✅ Target device found by name: $deviceName ($id)');
          }
          // For debugging: show what devices are being filtered out
          else {
            print('🚫 Filtered out: $deviceName ($id) RSSI: ${result.rssi}dBm');
          }
          
          if (shouldAddDevice && !students.containsKey(id)) {
            students[id] = StudentDevice(id: id);
            print('📱 Added to attendance list: $deviceName ($id) RSSI: ${result.rssi}dBm');
            
            // Show immediate feedback for each target device found
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('✅ Student found: $deviceName'),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          }
          
          if (mounted) {
            setState(() {
              _updatePresentCount();
            });
          }
        }
      });

      // Show progress updates and cleanup old devices
      Future.delayed(const Duration(seconds: 10), () {
        if (mounted && isScanning) {
          _cleanupOldDevices(); // Clean up devices not seen recently
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Scanning... Found ${students.length} device(s) so far'),
              backgroundColor: Colors.blue,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      });

      Future.delayed(const Duration(seconds: 10), () {
        if (mounted && isScanning) {
          _cleanupOldDevices(); // Clean up devices not seen recently
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Still scanning... Found ${students.length} device(s)'),
              backgroundColor: Colors.blue,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      });

      // Stop scanning after 45 seconds
      Future.delayed(const Duration(seconds: 10), () {
        if (mounted) {
          _cleanupOldDevices(); // Remove devices not seen recently
          _cleanupTimer?.cancel(); // Stop cleanup timer
          setState(() {
            isScanning = false;
          });
          
          if (students.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('❌ Target student devices not found!\n\nMake sure student device\n• Has Bluetooth ON\n• Is set to "Discoverable"\n• Is within 10 meters'),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 8),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('✅ Found ${students.length} target student device(s)!'),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      });
    } catch (e) {
      if (mounted) {
        _cleanupTimer?.cancel(); // Stop cleanup timer on error
        setState(() {
          isScanning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error starting scan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _stopScanning() {
    _cleanupTimer?.cancel();
    setState(() {
      isScanning = false;
    });
    FlutterBluePlus.stopScan();
    print('🛑 Scanning stopped manually');
  }

  Future<bool> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.bluetoothAdvertise,
      Permission.location,
    ].request();

    return statuses.values.every((status) => status.isGranted);
  }

  void _updatePresentCount() {
    presentCount = students.values.where((s) => s.present).length;
  }

  // Helper method to add more target devices easily
  void _addTargetDevice(String deviceId, String deviceName) {
    targetDevices.add(deviceId.toUpperCase());
    targetDeviceNames.add(deviceName);
  }

  // Re-evaluate existing devices when filter changes
  void _reapplyFilter() {
    final Map<String, StudentDevice> filteredStudents = {};
    
    for (var entry in students.entries) {
      final deviceId = entry.key;
      final student = entry.value;
      final result = scanResults[deviceId];
      
      if (result != null) {
        bool shouldKeep = false;
        
        // Apply same filtering logic as in scanning
        String normalizedId = deviceId.toUpperCase();
        String normalizedPlatformName = result.device.platformName.toLowerCase();
        String normalizedLocalName = result.advertisementData.localName.toLowerCase();
        
        if (targetDevices.contains(normalizedId)) {
          shouldKeep = true;
        } else if (targetDeviceNames.any((targetName) => 
            normalizedPlatformName.contains(targetName) ||
            normalizedLocalName.contains(targetName))) {
          shouldKeep = true;
        }
        
        if (shouldKeep) {
          filteredStudents[deviceId] = student;
        }
      }
    }
    
    students.clear();
    students.addAll(filteredStudents);
    _updatePresentCount();
  }

  // Clean up devices that haven't been seen recently (more than 8 seconds ago)
  void _cleanupOldDevices() {
    final now = DateTime.now();
    final cutoffTime = now.subtract(const Duration(seconds: 8));
    
    final List<String> devicesToRemove = [];
    
    for (var entry in lastSeenTimes.entries) {
      if (entry.value.isBefore(cutoffTime)) {
        devicesToRemove.add(entry.key);
      }
    }
    
    for (var deviceId in devicesToRemove) {
      final deviceName = _getDeviceName(deviceId);
      students.remove(deviceId);
      scanResults.remove(deviceId);
      lastSeenTimes.remove(deviceId);
      print('🗑️ Removed old device: $deviceName ($deviceId) - not seen for 8+ seconds');
    }
    
    if (devicesToRemove.isNotEmpty) {
      _updatePresentCount();
      print('📊 Cleanup complete: ${devicesToRemove.length} devices removed, ${students.length} devices remaining');
    }
  }

  void _addKnownDevices() async {
    try {
      // Get connected devices
      List<BluetoothDevice> connectedDevices = FlutterBluePlus.connectedDevices;
      
      for (var device in connectedDevices) {
        final id = device.remoteId.str;
        final deviceName = device.platformName.isNotEmpty 
            ? device.platformName 
            : 'Connected Device ${id.substring(0, 8)}';
        
        if (!students.containsKey(id)) {
          students[id] = StudentDevice(id: id);
          print('📱 Found connected device: $deviceName ($id)');
          
          if (mounted) {
            setState(() {
              _updatePresentCount();
            });
          }
        }
      }
    } catch (e) {
      print('Error getting connected devices: $e');
    }
  }





  void _markAllPresent() {
    setState(() {
      for (var student in students.values) {
        student.present = true;
      }
      _updatePresentCount();
    });
  }

  void _markAllAbsent() {
    setState(() {
      for (var student in students.values) {
        student.present = false;
      }
      _updatePresentCount();
    });
  }

  String _getDeviceName(String deviceId) {
    final result = scanResults[deviceId];
    if (result != null) {
      // Try platform name first (most reliable)
      if (result.device.platformName.isNotEmpty) {
        return result.device.platformName;
      }
      // Try advertisement local name
      if (result.advertisementData.localName.isNotEmpty) {
        return result.advertisementData.localName;
      }
      // Try manufacturer data for custom names
      if (result.advertisementData.manufacturerData.isNotEmpty) {
        return 'Bluetooth Device';
      }
    }
    return 'Device ${deviceId.substring(0, 8)}...';
  }

  int _getSignalStrength(String deviceId) {
    final result = scanResults[deviceId];
    if (result != null) {
      return result.rssi;
    }
    return -100; // Default weak signal
  }

  Widget _buildSignalStrengthIcon(int rssi) {
    IconData icon;
    Color color;
    
    if (rssi > -50) {
      icon = Icons.signal_cellular_4_bar;
      color = Colors.green;
    } else if (rssi > -70) {
      icon = Icons.signal_cellular_alt;
      color = Colors.orange;
    } else if (rssi > -90) {
      icon = Icons.signal_cellular_alt;
      color = Colors.orange;
    } else {
      icon = Icons.signal_cellular_null;
      color = Colors.red;
    }
    
    return Icon(icon, color: color, size: 20);
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.school, color: Colors.blue[600]),
            const SizedBox(width: 8),
            const Text('How to Take Attendance'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Follow these steps for successful attendance tracking:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              _buildHelpStep('1', 'Students must open the app and select "Student" mode'),
              _buildHelpStep('2', 'Students tap "Start Broadcasting" in their app'),
              _buildHelpStep('3', 'Students make their devices discoverable in Bluetooth settings'),
              _buildHelpStep('4', 'Tap the refresh button to scan for student devices'),
              _buildHelpStep('5', 'Mark attendance using the toggle switches'),
              _buildHelpStep('6', 'Tap "Save Attendance" when done'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lightbulb, color: Colors.amber[600], size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Tips',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text('• Students need to make devices discoverable every 2-5 minutes'),
                    const Text('• Closer devices will have stronger signal strength'),
                    const Text('• Use "Mark All Present" for quick attendance'),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    final authService = AuthService();
    await authService.signOut();
    
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
        (route) => false,
      );
    }
  }

  Future<bool> _onWillPop() async {
    // Close the app instead of going back to login
    SystemNavigator.pop();
    return false;
  }

  Widget _buildHelpStep(String number, String instruction) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.blue[600],
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              instruction,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          await _onWillPop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: const Text(
            'Presence+',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.blue[600],
          foregroundColor: Colors.white,
          elevation: 2,
          automaticallyImplyLeading: true,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
              tooltip: 'Menu',
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.help_outline),
              onPressed: _showHelpDialog,
              tooltip: 'Help',
            ),
            IconButton(
              icon: Icon(isScanning ? Icons.stop : Icons.refresh),
              onPressed: isScanning ? _stopScanning : _startScanning,
              tooltip: isScanning ? 'Stop Scanning' : 'Refresh Scan',
            ),
          ],
        ),
        drawer: Drawer(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue[600]!, Colors.blue[400]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(
                      Icons.school,
                      size: 48,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Teacher',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      AuthService().currentUser?.email ?? '',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.home),
                title: const Text('Home'),
                onTap: () {
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.class_),
                title: const Text('Manage Classes'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ManageClassesScreen()),
                  );
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text(
                  'Logout',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _logout();
                },
              ),
            ],
          ),
        ),
        body: Column(
        children: [
          // Status Card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue[600]!, Colors.blue[400]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Icon(Icons.devices, color: Colors.white, size: 28),
                    const SizedBox(height: 8),
                    Text(
                      '${students.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Devices Found',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.white, size: 28),
                    const SizedBox(height: 8),
                    Text(
                      '$presentCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Present',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
                Column(
                  children: [
                    Icon(
                      isScanning ? Icons.bluetooth_searching : Icons.bluetooth,
                      color: Colors.white,
                      size: 28,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isScanning ? 'Scanning...' : 'Tap to Scan',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Action Buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _markAllPresent,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Mark All Present'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _markAllAbsent,
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Mark All Absent'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Students List
          Expanded(
            child: students.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isScanning ? Icons.bluetooth_searching : Icons.bluetooth_disabled,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isScanning 
                              ? 'Scanning for student devices...' 
                              : students.isEmpty 
                                  ? 'Ready to scan for students'
                                  : 'No devices found',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (!isScanning) ...[
                          const SizedBox(height: 8),
                          Text(
                            students.isEmpty 
                                ? 'Tap the refresh button to start scanning'
                                : 'Tap refresh to scan again',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: students.length,
                    itemBuilder: (context, index) {
                      final student = students.values.elementAt(index);
                      final deviceName = _getDeviceName(student.id);
                      final signalStrength = _getSignalStrength(student.id);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: student.present 
                                ? Colors.green[100] 
                                : Colors.red[100],
                            child: Icon(
                              student.present 
                                  ? Icons.person 
                                  : Icons.person_outline,
                              color: student.present 
                                  ? Colors.green[700] 
                                  : Colors.red[700],
                            ),
                          ),
                          title: Text(
                            deviceName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'ID: ${student.id.substring(0, 12)}...',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildSignalStrengthIcon(signalStrength),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${signalStrength}dBm',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: Switch(
                            value: student.present,
                            onChanged: (value) {
                              setState(() {
                                student.present = value;
                                _updatePresentCount();
                              });
                            },
                            activeColor: Colors.green,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Export CSV Button
          FloatingActionButton(
            heroTag: "export",
            onPressed: _exportAttendanceData,
            backgroundColor: Colors.orange[600],
            foregroundColor: Colors.white,
            child: const Icon(Icons.file_download),
          ),
          const SizedBox(height: 12),
          // Save Attendance Button
          FloatingActionButton.extended(
            heroTag: "save",
            onPressed: _saveAttendance,
            icon: const Icon(Icons.save),
            label: const Text('Save Attendance'),
            backgroundColor: Colors.blue[600],
            foregroundColor: Colors.white,
          ),
        ],
      ),
      ),
    );
  }

  // Save attendance to database
  Future<void> _saveAttendance() async {
    if (students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No devices found to save attendance for'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Save to database
      final sessionId = await DatabaseService().saveAttendanceSession(
        students: students,
        scanResults: scanResults,
        notes: 'Bluetooth attendance session',
      );

      // Hide loading indicator
      if (mounted) Navigator.pop(context);

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Attendance saved successfully!\n'
              'Session ID: $sessionId\n'
              'Present: $presentCount/${students.length} devices',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      // Hide loading indicator
      if (mounted) Navigator.pop(context);
      
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving attendance: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  // Export attendance data to CSV
  Future<void> _exportAttendanceData() async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Export data
      await DatabaseService().exportToCSV();

      // Hide loading indicator
      if (mounted) Navigator.pop(context);

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Attendance data exported successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      // Hide loading indicator
      if (mounted) Navigator.pop(context);
      
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    // Clean up scanning when widget is disposed
    _cleanupTimer?.cancel();
    super.dispose();
  }
}