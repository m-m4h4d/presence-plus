import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../services/student_profile_service.dart';
import '../../../services/student_broadcast_service.dart';
import '../../../models/student_profile.dart';

class StudentBroadcastScreen extends StatefulWidget {
  const StudentBroadcastScreen({super.key});

  @override
  State<StudentBroadcastScreen> createState() => _StudentBroadcastScreenState();
}

class _StudentBroadcastScreenState extends State<StudentBroadcastScreen> {
  final StudentBroadcastService _broadcastService = StudentBroadcastService();
  
  bool isAdvertising = false;
  StudentProfile? _profile;
  bool _profileLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _broadcastService.stopBroadcasting();
    _broadcastService.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final profile = await StudentProfileService().getProfile(user.uid);
      
      setState(() {
        _profile = profile;
        _profileLoading = false;
      });
    } catch (e) {
      setState(() => _profileLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading profile: $e')),
        );
      }
    }
  }

  Future<void> _startBroadcasting() async {
    if (_profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile not loaded. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    print('=== STARTING BROADCAST ===');
    print('Student: ${_profile!.name}');
    print('Roll Number: ${_profile!.rollNumber}');

    // Check permissions
    print('Requesting permissions...');
    final permissionsGranted = await _broadcastService.requestPermissions();
    if (!permissionsGranted) {
      print('❌ Permissions denied');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bluetooth permissions required. Please enable in Settings.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
      return;
    }
    print('✅ Permissions granted');

    // Check device support
    print('Checking device support...');
    final isSupported = await _broadcastService.isSupported();
    if (!isSupported) {
      print('❌ Device does not support BLE advertising');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your device does not support BLE advertising'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
      return;
    }
    print('✅ Device supports BLE advertising');

    // Start broadcasting
    print('Starting broadcast...');
    final success = await _broadcastService.startBroadcasting(
      rollNumber: _profile!.rollNumber,
      name: _profile!.name,
      deviceName: _profile!.bluetoothDeviceId.isNotEmpty 
          ? _profile!.bluetoothDeviceId 
          : null,
    );

    if (success) {
      setState(() => isAdvertising = true);
      print('✅ Broadcasting started successfully');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Broadcasting started! Keep this screen open.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } else {
      print('❌ Failed to start broadcasting');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to start broadcasting. Check console for details.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _stopBroadcasting() async {
    await _broadcastService.stopBroadcasting();
    setState(() => isAdvertising = false);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Broadcasting stopped'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mark Attendance'),
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
      ),
      body: _profileLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.indigo[600]!, Colors.indigo[400]!],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your Profile',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _profile?.name ?? 'Student',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Roll No: ${_profile?.rollNumber ?? 'N/A'}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Status Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isAdvertising ? Colors.green[50] : Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isAdvertising ? Colors.green : Colors.grey[300]!,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          isAdvertising ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                          size: 64,
                          color: isAdvertising ? Colors.green : Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isAdvertising ? 'Broadcasting Active' : 'Not Broadcasting',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isAdvertising ? Colors.green[700] : Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isAdvertising
                              ? 'Your attendance is being broadcast'
                              : 'Start broadcasting to mark attendance',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Control Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: isAdvertising ? _stopBroadcasting : _startBroadcasting,
                      icon: Icon(isAdvertising ? Icons.stop : Icons.bluetooth),
                      label: Text(
                        isAdvertising ? 'Stop Broadcasting' : 'Start Broadcasting',
                        style: const TextStyle(fontSize: 16),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isAdvertising ? Colors.red : Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Instructions Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.blue[700]),
                            const SizedBox(width: 8),
                            Text(
                              'How it works',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[700],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildInstructionStep('1', 'Tap "Start Broadcasting" button'),
                        _buildInstructionStep('2', 'Keep this screen open'),
                        _buildInstructionStep('3', 'Wait for teacher to scan'),
                        _buildInstructionStep('4', 'Your attendance will be marked automatically'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Important Notes
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.amber[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.amber[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.warning_amber, color: Colors.amber[700]),
                            const SizedBox(width: 8),
                            Text(
                              'Important',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber[700],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '• Keep Bluetooth enabled\n'
                          '• Stay within 10 meters of teacher\n'
                          '• Keep app in foreground\n'
                          '• Don\'t close the app while broadcasting',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.amber[900],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
}
