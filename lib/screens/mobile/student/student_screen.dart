import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:universal_ble/universal_ble.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import '../../../services/auth_service.dart';
import '../../../services/student_profile_service.dart';
import '../../../models/student_profile.dart';
import '../role_selection_screen.dart';

class StudentScreen extends StatefulWidget {
  const StudentScreen({super.key});

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  bool isAdvertising = false;
  bool bluetoothEnabled = false;
  Timer? _advertisingTimer;
  int _connectionAttempts = 0;

  @override
  void initState() {
    super.initState();
    _checkBluetoothState();
  }

  @override
  void dispose() {
    _stopAdvertising();
    super.dispose();
  }

  Future<void> _checkBluetoothState() async {
    try {
      final state = await FlutterBluePlus.adapterState.first;
      setState(() {
        bluetoothEnabled = state == AvailabilityState.poweredOn;
      });
    } catch (e) {
      print('Error checking Bluetooth state: $e');
    }
  }

  Future<void> _enableBluetooth() async {
    try {
      if (Platform.isAndroid) {
        // Request to turn on Bluetooth
        await FlutterBluePlus.turnOn();
        
        // Wait a bit for Bluetooth to turn on
        await Future.delayed(const Duration(seconds: 2));
        
        // Check state again
        await _checkBluetoothState();
        
        if (bluetoothEnabled && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bluetooth enabled!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enable Bluetooth in Settings'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<void> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.location,
    ].request();

    bool allGranted = statuses.values.every((status) => status.isGranted);
    
    if (!allGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bluetooth permissions required'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _startAdvertising() async {
    await _requestPermissions();
    
    // Check Bluetooth state first
    await _checkBluetoothState();
    
    if (!bluetoothEnabled) {
      // Try to enable Bluetooth automatically
      final shouldEnable = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.bluetooth_disabled, color: Colors.orange),
              SizedBox(width: 8),
              Expanded(child: Text('Bluetooth Off')),
            ],
          ),
          content: const Text('Enable Bluetooth for attendance?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Enable'),
            ),
          ],
        ),
      );

      if (shouldEnable == true) {
        await _enableBluetooth();
        
        // Check again after enabling
        await _checkBluetoothState();
        
        if (!bluetoothEnabled) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Enable Bluetooth in Settings'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }
      } else {
        return;
      }
    }
  }

    try {
      final user = AuthService().currentUser;
      if (user == null) {
        throw Exception('Not logged in');
      }

      // Start BLE advertising using native implementation
      await UniversalBleService.startAdvertising(user.uid);

    setState(() {
      isAdvertising = true;
      _connectionAttempts = 0;
    });

    // Start multiple broadcasting methods
    _startMultipleAdvertising();

    // Auto-refresh discoverability every 4 minutes
    _advertisingTimer = Timer.periodic(const Duration(minutes: 4), (timer) {
      if (isAdvertising) {
        _refreshDiscoverability();
      }
    });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.broadcast_on_personal, color: Colors.white),
                SizedBox(width: 8),
                Text('Broadcasting! Keep app open during attendance.'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
          content: const Text('Enable Bluetooth for attendance?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Enable'),
            ),
          ],
        ),
      );

      if (shouldEnable == true) {
        await _enableBluetooth();
        
        // Check again after enabling
        await _checkBluetoothState();
        
        if (!bluetoothEnabled) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Enable Bluetooth in Settings'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }
      } else {
        return;
      }
    }

    setState(() {
      isAdvertising = true;
      _connectionAttempts = 0;
    });

    // Start multiple broadcasting methods
    _startMultipleAdvertising();

    // Auto-refresh discoverability every 4 minutes
    _advertisingTimer = Timer.periodic(const Duration(minutes: 4), (timer) {
      if (isAdvertising) {
        _refreshDiscoverability();
      }
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.broadcast_on_personal, color: Colors.white),
              const SizedBox(width: 8),
              const Text('Now broadcasting!'),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
      
      // Show the discoverability instructions automatically
      Future.delayed(const Duration(seconds: 2), () {
        _showDiscoverabilityInstructions();
      });
    }
  }

  Future<void> _startMultipleAdvertising() async {
    // Show instructions immediately
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('IMPORTANT: Go to Bluetooth settings and make this device discoverable!'),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Show Steps',
            textColor: Colors.white,
            onPressed: _showDiscoverabilityInstructions,
          ),
        ),
      );
      
      // Auto-show instructions after 1 second
      Future.delayed(const Duration(seconds: 1), () {
        _showDiscoverabilityInstructions();
      });
    }
  }

  void _refreshDiscoverability() {
    setState(() {
      _connectionAttempts++;
    });
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.refresh, color: Colors.white),
              const SizedBox(width: 8),
              const Text('Refreshing discoverability...'),
            ],
          ),
          backgroundColor: Colors.blue,
          duration: const Duration(seconds: 2),
        ),
      );
    }
    
    // Restart advertising methods
    _startMultipleAdvertising();
  }

  Future<void> _stopAdvertising() async {
    setState(() {
      isAdvertising = false;
    });

    // Cancel timers
    _advertisingTimer?.cancel();

    try {
      await FlutterBluePlus.stopScan();
    } catch (e) {
      print('Error stopping scan: $e');
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.stop, color: Colors.white),
              const SizedBox(width: 8),
              const Text('Stopped broadcasting'),
            ],
          ),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  Future<void> _stopAdvertising() async {
    setState(() {
      isAdvertising = false;
    });

    // Cancel timers
    _advertisingTimer?.cancel();

    try {
      await FlutterBluePlus.stopScan();
    } catch (e) {
      print('Error stopping scan: $e');
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.stop, color: Colors.white),
              const SizedBox(width: 8),
              const Text('Stopped broadcasting'),
            ],
          ),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _showDiscoverabilityInstructions() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.bluetooth, color: Colors.blue[600]),
            const SizedBox(width: 8),
            const Text('Make Device Discoverable'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: const Text(
                  'IMPORTANT: Your device must be discoverable for teachers to detect you!',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Follow these steps:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              const SizedBox(height: 12),
              _buildInstructionStep('1', 'Open Settings app on your phone'),
              _buildInstructionStep('2', 'Tap "Bluetooth" or "Connected devices"'),
              _buildInstructionStep('3', 'Turn ON Bluetooth if it\'s off'),
              _buildInstructionStep('4', 'Tap your device name at the top OR look for "Discoverable" option'),
              _buildInstructionStep('5', 'Enable "Make device discoverable" or "Visible to other devices"'),
              _buildInstructionStep('6', 'Keep this setting ON while using the app'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.timer, color: Colors.orange[600], size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Time Limit',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text('Device will be discoverable for 2-5 minutes. You may need to repeat this process.'),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // You could add logic here to open Bluetooth settings directly
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[600],
              foregroundColor: Colors.white,
            ),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionStep(String number, String instruction) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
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

  Future<void> _logout() async {
    await _stopAdvertising();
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

  void _showProfileDialog() {
    if (_profile == null) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.person, color: Colors.indigo),
            SizedBox(width: 8),
            Text('My Profile'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileRow('Name', _profile!.name),
            const SizedBox(height: 12),
            _buildProfileRow('Roll Number', _profile!.rollNumber),
            const SizedBox(height: 12),
            _buildProfileRow('Email', _profile!.email),
            const SizedBox(height: 12),
            _buildProfileRow('Bluetooth ID', _profile!.bluetoothDeviceId),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    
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
          title: Text(
            'Presence+ - Student',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: screenWidth * 0.045,
            ),
          ),
          backgroundColor: Colors.indigo[600],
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
        ),
        drawer: Drawer(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.indigo[600]!, Colors.indigo[400]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(
                      Icons.person,
                      size: 48,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Student',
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
        body: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: screenWidth * 0.05,
            vertical: 16,
          ),
          child: Column(
            children: [
              // Status Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(screenWidth * 0.08),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isAdvertising 
                        ? [Colors.green[600]!, Colors.teal[400]!]
                        : [Colors.grey[600]!, Colors.grey[400]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: (isAdvertising ? Colors.green : Colors.grey).withOpacity(0.4),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: EdgeInsets.all(screenWidth * 0.04),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isAdvertising ? Icons.broadcast_on_personal : Icons.bluetooth_disabled,
                        size: screenWidth * 0.16,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isAdvertising ? 'BROADCASTING ACTIVE' : 'READY TO BROADCAST',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: screenWidth * 0.05,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isAdvertising 
                          ? 'Keep app open during attendance!\nTeachers can detect you automatically.'
                          : 'Enable broadcasting to be detected',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: screenWidth * 0.04,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Bluetooth Status Card
              _buildInfoCard(
                icon: bluetoothEnabled ? Icons.bluetooth : Icons.bluetooth_disabled,
                title: 'Bluetooth Status',
                value: bluetoothEnabled ? 'Enabled' : 'Disabled',
                color: bluetoothEnabled ? Colors.green : Colors.red,
              ),

              const SizedBox(height: 20),

              // Main Action Button
              Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: (isAdvertising ? Colors.red : Colors.green).withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: isAdvertising ? _stopAdvertising : _startAdvertising,
                  icon: Icon(
                    isAdvertising ? Icons.stop_circle : Icons.play_circle_filled,
                    size: screenWidth * 0.07,
                  ),
                  label: Text(
                    isAdvertising ? 'Stop Broadcasting' : 'Start Broadcasting',
                    style: TextStyle(
                      fontSize: screenWidth * 0.045,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isAdvertising ? Colors.red[500] : Colors.green[500],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Info Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700]),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Keep the app open during attendance. No manual Bluetooth settings needed!',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _advertisingTimer?.cancel();
    
    if (isAdvertising) {
      FlutterBluePlus.stopScan();
    }
    
    super.dispose();
  }
}