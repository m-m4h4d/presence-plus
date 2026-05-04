import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../../../services/student_profile_service.dart';
import '../../../services/student_scan_service.dart';
import '../../../services/attendance_service.dart';
import '../../../models/student_profile.dart';
import '../../../models/class_model.dart';

class StudentBroadcastScreen extends StatefulWidget {
  final ClassModel classModel;
  const StudentBroadcastScreen({super.key, required this.classModel});

  @override
  State<StudentBroadcastScreen> createState() => _StudentBroadcastScreenState();
}

class _StudentBroadcastScreenState extends State<StudentBroadcastScreen> {
  final StudentScanService _scanService = StudentScanService();
  bool _isScanning = false;
  StudentProfile? _profile;
  bool _profileLoading = true;
  bool _alreadyMarked = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _scanService.dispose();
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading profile: $e')));
      }
    }
  }

  Future<void> _startScanningForAttendance() async {
    if (_profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile not loaded. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final hasPermissions = await _scanService.requestPermissions();
    if (!hasPermissions) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bluetooth permissions are required to scan'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() {
      _isScanning = true;
      _alreadyMarked = false;
    });

    try {
      // 1. Fetch active session from Firebase for this specific class
      final sessionData = await AttendanceService().getActiveSessionForClass(
        widget.classModel.id,
      );

      if (sessionData == null) {
        throw Exception(
          'No active class session found for ${widget.classModel.className} right now.',
        );
      }

      final String sessionId = sessionData['sessionId'];
      final String sessionUuid = sessionData['sessionUuid'];
      final String teacherDeviceName = sessionData['teacherDeviceName'] ?? '';

      if (teacherDeviceName.isEmpty) {
        throw Exception(
          'Session data is incomplete. Ask your teacher to restart the session.',
        );
      }

      debugPrint(
        'StudentScreen: Will scan for device named "$teacherDeviceName"',
      );

      // 2. Start scanning — match by device name
      final success = await _scanService.startScanning(
        sessionUuid: sessionUuid,
        teacherDeviceName: teacherDeviceName,
        onFound: () async {
          if (_alreadyMarked) return;
          _alreadyMarked = true;

          await _scanService.stopScanning();

          await _markAttendance(sessionId, 'ble_scan');

          if (mounted) {
            setState(() => _isScanning = false);
            _showSuccessScreen();
          }
        },
      );

      if (success) {
        // 3. Setup 30-second timeout
        Future.delayed(const Duration(seconds: 30), () async {
          if (mounted && _isScanning && !_alreadyMarked) {
            await _scanService.stopScanning();
            setState(() => _isScanning = false);

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Teacher not found. Ensure you are nearby and try again.',
                  ),
                  backgroundColor: Colors.orange,
                  duration: Duration(seconds: 4),
                ),
              );
            }
          }
        });
      } else {
        setState(() => _isScanning = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to start scanning. Check Bluetooth.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isScanning = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _markAttendance(String sessionId, String method) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _profile == null) return;

    final recordsSnapshot =
        await FirebaseFirestore.instance
            .collection('attendance_sessions')
            .doc(sessionId)
            .collection('records')
            .where('studentId', isEqualTo: user.uid)
            .get();

    if (recordsSnapshot.docs.isEmpty) return;

    final recordDoc = recordsSnapshot.docs.first;

    // Strict overwrite protection
    await recordDoc.reference.set({
      'status': 'present',
      'markingMethod': method,
      'markedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));

    // Update count
    await AttendanceService().markPresent(
      sessionId: sessionId,
      studentId: user.uid,
      markingMethod: method,
    );
  }

  Future<void> _stopScanning() async {
    await _scanService.stopScanning();
    setState(() => _isScanning = false);
  }

  void _showSuccessScreen() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 80),
                const SizedBox(height: 20),
                const Text(
                  'Attendance Marked Successfully!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context); // Close dialog
                    Navigator.pop(context); // Go back
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Back to Home'),
                ),
              ],
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mark Attendance - ${widget.classModel.className}'),
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
      ),
      body:
          _profileLoading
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
                        color: _isScanning ? Colors.blue[50] : Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _isScanning ? Colors.blue : Colors.grey[300]!,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          if (_isScanning)
                            const CircularProgressIndicator()
                          else
                            Icon(
                              Icons.bluetooth_searching,
                              size: 64,
                              color: Colors.grey[600],
                            ),
                          const SizedBox(height: 16),
                          Text(
                            _isScanning
                                ? 'Scanning for Teacher...'
                                : 'Ready to Mark Attendance',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color:
                                  _isScanning
                                      ? Colors.blue[700]
                                      : Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isScanning
                                ? 'Please wait, checking for teacher\'s signal.'
                                : 'Tap the button below when teacher starts class session.',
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
                        onPressed:
                            _isScanning
                                ? _stopScanning
                                : _startScanningForAttendance,
                        icon: Icon(
                          _isScanning ? Icons.stop : Icons.bluetooth_searching,
                        ),
                        label: Text(
                          _isScanning
                              ? 'Stop Scanning'
                              : 'Scan & Mark Attendance',
                          style: const TextStyle(fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _isScanning ? Colors.red : Colors.green,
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
                          _buildInstructionStep(
                            '1',
                            'Wait for teacher to start class session',
                          ),
                          _buildInstructionStep(
                            '2',
                            'Tap "Scan & Mark Attendance" button',
                          ),
                          _buildInstructionStep(
                            '3',
                            'Your phone will find the teacher automatically',
                          ),
                          _buildInstructionStep(
                            '4',
                            'Success screen will appear',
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
            child: Text(instruction, style: const TextStyle(fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
