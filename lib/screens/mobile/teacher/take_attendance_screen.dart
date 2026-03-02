import 'package:flutter/material.dart';
import 'package:universal_ble/universal_ble.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import '../../../models/class_model.dart';
import '../../../models/student_profile.dart';
import '../../../models/attendance_record.dart';
import '../../../services/class_service.dart';
import '../../../services/attendance_service.dart';
import '../../../services/universal_ble_service.dart';
import 'attendance_summary_screen.dart';

class TakeAttendanceScreen extends StatefulWidget {
  final ClassModel classModel;

  const TakeAttendanceScreen({super.key, required this.classModel});

  @override
  State<TakeAttendanceScreen> createState() => _TakeAttendanceScreenState();
}

class _TakeAttendanceScreenState extends State<TakeAttendanceScreen> {
  List<StudentProfile> _students = [];
  List<AttendanceRecord> _attendanceRecords = [];
  bool _isLoading = true;
  bool _isScanning = false;
  String? _sessionId;
  Set<String> _detectedStudentIds = {};

  @override
  void initState() {
    super.initState();
    _loadStudentsAndCreateSession();
  }

  @override
  void dispose() {
    _stopScanning();
    super.dispose();
  }

  Future<void> _loadStudentsAndCreateSession() async {
    setState(() => _isLoading = true);
    try {
      final students = await ClassService().getEnrolledStudents(widget.classModel.id);
      
      if (students.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No students enrolled in this class')),
          );
          Navigator.pop(context);
        }
        return;
      }

      final sessionId = await AttendanceService().createSession(
        classId: widget.classModel.id,
        className: widget.classModel.className,
        section: widget.classModel.section,
        teacherId: widget.classModel.teacherId,
        teacherName: widget.classModel.teacherName,
        students: students,
      );

      final records = await AttendanceService().getSessionRecords(sessionId);

      setState(() {
        _students = students;
        _sessionId = sessionId;
        _attendanceRecords = records;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _onStudentDetected(int hash, int rssi) {
    print('Student detected with hash: $hash, RSSI: $rssi');
    
    // Check if this hash matches any enrolled student
    for (var record in _attendanceRecords) {
      if (record.status == 'absent' && UniversalBleService.matchesHash(record.studentId, hash)) {
        print('MATCH FOUND! Marking ${record.studentName} present');
        _markStudentPresent(record.studentId, 'auto');
        _detectedStudentIds.add(record.studentId);
        break;
      }
    }
  }

  Future<void> _startScanning() async {
    final state = await UniversalBleService.getBluetoothAvailability();
    final isBluetoothOn = state == AvailabilityState.poweredOn;
    
    if (!isBluetoothOn) {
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
          content: const Text('Enable Bluetooth to scan for students?'),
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
        try {
          await UniversalBleService.enableBluetooth();
          await Future.delayed(const Duration(seconds: 2));
          
          final newState = await UniversalBleService.getBluetoothAvailability();
          if (newState != AvailabilityState.poweredOn) {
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
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Bluetooth enabled!'),
                backgroundColor: Colors.green,
              ),
            );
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
          return;
        }
      } else {
        return;
      }
    }
    
    // Request permissions - don't block if some are already granted
    try {
      await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.location,
      ].request();
    } catch (e) {
      print('Permission request error: $e');
    }

    setState(() {
      _isScanning = true;
      _detectedStudentIds.clear();
    });

    try {
      // Start scanning with universal_ble
      UniversalBle.onScanResult = (bleDevice) {
        try {
          print('Detected device: ${bleDevice.deviceId}');
          print('  RSSI: ${bleDevice.rssi}');
          print('  Name: ${bleDevice.name}');
          
          // Check manufacturer data - universal_ble returns Uint8List directly
          final manufacturerData = bleDevice.manufacturerData;
          
          if (manufacturerData != null && manufacturerData.isNotEmpty) {
            print('Manufacturer data found, length: ${manufacturerData.length}');
            
            // The first 2 bytes are the company ID (little-endian)
            if (manufacturerData.length >= 6) { // 2 bytes company ID + 4 bytes hash
              final companyId = (manufacturerData[1] << 8) | manufacturerData[0];
              print('Manufacturer ID: $companyId');
              
              // Check if this is our manufacturer ID (0xFFFF = 65535)
              if (companyId == UniversalBleService.manufacturerId) {
                try {
                  // Extract the hash (skip first 2 bytes which are company ID)
                  final hashBytes = manufacturerData.sublist(2, 6);
                  final studentHash = UniversalBleService.decodeStudentHash(hashBytes);
                  print('Decoded student hash: $studentHash');
                  
                  _onStudentDetected(studentHash, bleDevice.rssi ?? -100);
                } catch (e) {
                  print('Error decoding student hash: $e');
                }
              }
            }
          } else {
            print('No manufacturer data for this device');
          }
        } catch (e) {
          print('Error processing scan result: $e');
        }
      };

      await UniversalBle.startScan();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Scanning for students... (60 seconds)'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }

      // Auto-stop after 60 seconds
      Future.delayed(const Duration(seconds: 60), () {
        if (_isScanning && mounted) {
          _stopScanning();
          final detectedCount = _detectedStudentIds.length;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Scan complete! Detected $detectedCount student(s)'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      });
    } catch (e) {
      setState(() => _isScanning = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scan error: $e')),
        );
      }
    }
  }

  Future<void> _stopScanning() async {
    await UniversalBle.stopScan();
    setState(() => _isScanning = false);
  }

  Future<void> _markStudentPresent(String studentId, String method) async {
    if (_sessionId == null) return;

    try {
      await AttendanceService().markPresent(
        sessionId: _sessionId!,
        studentId: studentId,
        markingMethod: method,
      );

      final records = await AttendanceService().getSessionRecords(_sessionId!);
      setState(() {
        _attendanceRecords = records;
      });

      // No popup for auto-detection - just update the UI silently
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _markStudentAbsent(String studentId) async {
    if (_sessionId == null) return;

    try {
      await AttendanceService().markAbsent(
        sessionId: _sessionId!,
        studentId: studentId,
      );

      final records = await AttendanceService().getSessionRecords(_sessionId!);
      setState(() {
        _attendanceRecords = records;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _finishAttendance() async {
    if (_sessionId == null) return;

    await _stopScanning();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finish Attendance'),
        content: const Text('Are you sure you want to finish taking attendance?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Finish'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await AttendanceService().endSession(_sessionId!);
        
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => AttendanceSummaryScreen(sessionId: _sessionId!),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final presentCount = _attendanceRecords.where((r) => r.status == 'present').length;
    final totalCount = _attendanceRecords.length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.classModel.className),
            Text(
              '${widget.classModel.section} • ${widget.classModel.semester}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.indigo[600]!, Colors.indigo[400]!],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem('Total', totalCount.toString(), Icons.people),
                      _buildStatItem('Present', presentCount.toString(), Icons.check_circle),
                      _buildStatItem('Absent', (totalCount - presentCount).toString(), Icons.cancel),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isScanning ? _stopScanning : _startScanning,
                      icon: Icon(_isScanning ? Icons.stop : Icons.bluetooth_searching),
                      label: Text(_isScanning ? 'Stop Scanning (BLE)' : 'Start Scanning (BLE)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isScanning ? Colors.red : Colors.blue[600],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _attendanceRecords.length,
                    itemBuilder: (context, index) {
                      final record = _attendanceRecords[index];
                      final student = _students.firstWhere((s) => s.userId == record.studentId);
                      return _buildStudentCard(student, record);
                    },
                  ),
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: _finishAttendance,
            icon: const Icon(Icons.check),
            label: const Text('Finish Attendance'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 32),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildStudentCard(StudentProfile student, AttendanceRecord record) {
    final isPresent = record.status == 'present';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isPresent ? Colors.green[50] : null,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isPresent ? Colors.green : Colors.grey[300],
          child: Icon(
            isPresent ? Icons.check : Icons.person,
            color: isPresent ? Colors.white : Colors.grey[600],
          ),
        ),
        title: Text(
          student.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: isPresent ? null : TextDecoration.none,
          ),
        ),
        subtitle: Text(student.rollNumber),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (record.markingMethod == 'auto' && isPresent)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Auto',
                  style: TextStyle(fontSize: 10, color: Colors.blue),
                ),
              ),
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(
                isPresent ? Icons.close : Icons.check,
                color: isPresent ? Colors.red : Colors.green,
              ),
              onPressed: () {
                if (isPresent) {
                  _markStudentAbsent(student.userId);
                } else {
                  _markStudentPresent(student.userId, 'manual');
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
