import 'package:flutter/material.dart';
import 'dart:async';
import '../../../models/class_model.dart';
import '../../../models/student_profile.dart';
import '../../../models/attendance_record_v2.dart';
import '../../../services/class_service.dart';
import '../../../services/attendance_service.dart';
import '../../../services/teacher_scan_service.dart';
import 'attendance_summary_screen.dart';

class TakeAttendanceScreen extends StatefulWidget {
  final ClassModel classModel;

  const TakeAttendanceScreen({super.key, required this.classModel});

  @override
  State<TakeAttendanceScreen> createState() => _TakeAttendanceScreenState();
}

class _TakeAttendanceScreenState extends State<TakeAttendanceScreen> {
  final TeacherScanService _scanService = TeacherScanService();

  List<StudentProfile> _students = [];
  List<AttendanceRecordV2> _attendanceRecords = [];
  bool _isLoading = true;
  bool _isScanning = false;
  String? _sessionId;
  StreamSubscription? _scanSubscription;
  final Set<String> _detectedStudents = {};
  Map<String, DetectedStudent> _allDetectedDevices = {};

  @override
  void initState() {
    super.initState();
    _loadStudentsAndCreateSession();
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _scanService.dispose();
    super.dispose();
  }

  Future<void> _loadStudentsAndCreateSession() async {
    setState(() => _isLoading = true);
    try {
      print('=== LOADING STUDENTS FOR ATTENDANCE ===');
      print('Class ID: ${widget.classModel.id}');
      print('Class Name: ${widget.classModel.className}');

      final students = await ClassService().getEnrolledStudents(
        widget.classModel.id,
      );
      print('Found ${students.length} enrolled students');

      for (var student in students) {
        print('Student: ${student.name} (${student.rollNumber})');
      }

      if (students.isEmpty) {
        print('❌ No students enrolled in this class');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No students enrolled in this class')),
          );
          Navigator.pop(context);
        }
        return;
      }

      print('Creating attendance session...');
      // Create attendance session
      final sessionId = await AttendanceService().createSession(
        classId: widget.classModel.id,
        className: widget.classModel.className,
        section: widget.classModel.section,
        teacherId: widget.classModel.teacherId,
        teacherName: widget.classModel.teacherName,
        students: students,
      );
      print('Session created: $sessionId');

      print('Loading attendance records...');
      final records = await AttendanceService().getSessionRecords(sessionId);
      print('Loaded ${records.length} attendance records');

      setState(() {
        _students = students;
        _sessionId = sessionId;
        _attendanceRecords = records;
        _isLoading = false;
      });

      print('✅ Take Attendance screen ready');
      print('Students: ${_students.length}');
      print('Records: ${_attendanceRecords.length}');
    } catch (e, stackTrace) {
      print('❌ Error loading students: $e');
      print('Stack trace: $stackTrace');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _startScanning() async {
    // Check Bluetooth
    if (!await _scanService.isBluetoothEnabled()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enable Bluetooth to scan for students'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Check location services
    if (!await _scanService.isLocationEnabled()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please enable Location services for Bluetooth scanning',
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
          ),
        );
      }
      return;
    }

    // Request permissions
    final permissionsGranted = await _scanService.requestPermissions();
    if (!permissionsGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bluetooth permissions are required'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() {
      _isScanning = true;
      _detectedStudents.clear();
    });

    // Start scanning (with UUID filter)
    final success = await _scanService.startScanning(useUuidFilter: true);

    if (!success) {
      setState(() => _isScanning = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to start scanning'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Listen to detected students
    _scanSubscription = _scanService.studentsStream.listen((detectedStudents) {
      setState(() {
        _allDetectedDevices = Map.from(detectedStudents);
      });

      for (var detected in detectedStudents.values) {
        // Match detected device with enrolled students by Bluetooth device name OR roll number
        for (var record in _attendanceRecords) {
          final student = _students.firstWhere(
            (s) => s.userId == record.studentId,
          );

          // Match by Bluetooth device name OR truncated roll number (last 4 digits)
          final matchByDeviceName =
              student.bluetoothDeviceId.isNotEmpty &&
              student.bluetoothDeviceId == detected.rollNumber;

          final shortRollNumber =
              student.rollNumber.length > 4
                  ? student.rollNumber.substring(student.rollNumber.length - 4)
                  : student.rollNumber;
          final matchByRollNumber = detected.rollNumber == shortRollNumber;

          final isMatch = matchByDeviceName || matchByRollNumber;

          if (isMatch && record.status == 'absent') {
            print(
              '✅ Matched: ${student.name} with detected ${detected.rollNumber}',
            );
            _markStudentPresent(record.studentId, 'auto');
            _detectedStudents.add(detected.rollNumber);
          }
        }
      }
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Scanning for broadcasting students...'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _stopScanning() async {
    await _scanService.stopScanning();
    await _scanSubscription?.cancel();

    setState(() => _isScanning = false);

    if (mounted) {
      final detectedCount = _detectedStudents.length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Scan stopped. Detected $detectedCount student(s)'),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );
    }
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _finishAttendance() async {
    if (_sessionId == null) return;

    await _stopScanning();

    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Finish Attendance'),
            content: const Text(
              'Are you sure you want to finish taking attendance?',
            ),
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
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  // void _showManualMatchDialog(DetectedStudent device) {
  //   showDialog(
  //     context: context,
  //     builder:
  //         (context) => AlertDialog(
  //           title: const Text('Match Device with Student'),
  //           content: Column(
  //             mainAxisSize: MainAxisSize.min,
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Text(
  //                 'Device: ${device.rollNumber.isEmpty ? "Unknown" : device.rollNumber}',
  //               ),
  //               Text('ID: ${device.deviceId}'),
  //               Text('Signal: ${device.rssi} dBm'),
  //               const SizedBox(height: 16),
  //               const Text('Select student to mark present:'),
  //               const SizedBox(height: 8),
  //               SizedBox(
  //                 height: 200,
  //                 width: double.maxFinite,
  //                 child: ListView.builder(
  //                   shrinkWrap: true,
  //                   itemCount: _attendanceRecords.length,
  //                   itemBuilder: (context, index) {
  //                     final record = _attendanceRecords[index];
  //                     final student = _students.firstWhere(
  //                       (s) => s.userId == record.studentId,
  //                     );

  //                     if (record.status == 'present')
  //                       return const SizedBox.shrink();

  //                     return ListTile(
  //                       title: Text(student.name),
  //                       subtitle: Text('Roll No: ${student.rollNumber}'),
  //                       onTap: () {
  //                         Navigator.pop(context);
  //                         _markStudentPresent(student.userId, 'manual');
  //                         ScaffoldMessenger.of(context).showSnackBar(
  //                           SnackBar(
  //                             content: Text('${student.name} marked present'),
  //                             backgroundColor: Colors.green,
  //                           ),
  //                         );
  //                       },
  //                     );
  //                   },
  //                 ),
  //               ),
  //             ],
  //           ),
  //           actions: [
  //             TextButton(
  //               onPressed: () => Navigator.pop(context),
  //               child: const Text('Cancel'),
  //             ),
  //           ],
  //         ),
  //   );
  // }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.help_outline, color: Colors.indigo[600]),
                const SizedBox(width: 8),
                const Text('How to Take Attendance'),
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
                      'This system uses Bluetooth Low Energy (BLE) to detect students',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Steps:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  _buildHelpStep(
                    '1',
                    'Students must open their app and tap "Start Broadcasting"',
                  ),
                  _buildHelpStep('2', 'Tap "Start Scanning" button below'),
                  _buildHelpStep(
                    '3',
                    'Wait for students to be detected automatically',
                  ),
                  _buildHelpStep(
                    '4',
                    'Manually mark any remaining students if needed',
                  ),
                  _buildHelpStep('5', 'Tap "Finish Attendance" when done'),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.lightbulb,
                              color: Colors.green[600],
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Tips',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '• Ensure Bluetooth and Location are enabled',
                        ),
                        const Text('• Students should be within 10 meters'),
                        const Text(
                          '• Scan restarts automatically every 45 seconds',
                        ),
                        const Text('• Keep app in foreground for best results'),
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

  Widget _buildHelpStep(String number, String instruction) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.indigo[600],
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

  @override
  Widget build(BuildContext context) {
    final presentCount =
        _attendanceRecords.where((r) => r.status == 'present').length;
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
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: _showHelpDialog,
            tooltip: 'Help',
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  // Stats Card - Compact
                  Container(
                    margin: const EdgeInsets.all(12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.indigo[600]!, Colors.indigo[400]!],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(
                          'Total',
                          totalCount.toString(),
                          Icons.people,
                        ),
                        _buildStatItem(
                          'Present',
                          presentCount.toString(),
                          Icons.check_circle,
                        ),
                        _buildStatItem(
                          'Absent',
                          (totalCount - presentCount).toString(),
                          Icons.cancel,
                        ),
                      ],
                    ),
                  ),

                  // Scan Button - Compact
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isScanning ? _stopScanning : _startScanning,
                        icon: Icon(
                          _isScanning ? Icons.stop : Icons.bluetooth_searching,
                        ),
                        label: Text(
                          _isScanning ? 'Stop Scanning' : 'Start Scanning',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _isScanning ? Colors.red : Colors.blue[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Detected Devices Section - Collapsible (Only show matched students)
                  if (_isScanning && _allDetectedDevices.isNotEmpty)
                    Builder(
                      builder: (context) {
                        // Filter to show devices that match enrolled students
                        final matchedDevices =
                            _allDetectedDevices.values.where((device) {
                              // Check if device matches any enrolled student
                              return _students.any((student) {
                                // Match by device name
                                final matchByDeviceName =
                                    student.bluetoothDeviceId.isNotEmpty &&
                                    student.bluetoothDeviceId ==
                                        device.rollNumber;

                                // Match by truncated roll number
                                final shortRollNumber =
                                    student.rollNumber.length > 4
                                        ? student.rollNumber.substring(
                                          student.rollNumber.length - 4,
                                        )
                                        : student.rollNumber;
                                final matchByRollNumber =
                                    device.rollNumber == shortRollNumber;

                                return matchByDeviceName || matchByRollNumber;
                              });
                            }).toList();

                        // Only show section if there are matched devices
                        if (matchedDevices.isEmpty) {
                          return const SizedBox.shrink();
                        }

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Card(
                            margin: EdgeInsets.zero,
                            color: Colors.green[50],
                            child: ExpansionTile(
                              title: Text(
                                'Detected Students (${matchedDevices.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Colors.green,
                                ),
                              ),
                              subtitle: const Text(
                                'Broadcasting students nearby',
                                style: TextStyle(fontSize: 12),
                              ),
                              children:
                                  matchedDevices.map((device) {
                                    // Find the matching enrolled student
                                    final matchedStudent = _students.firstWhere(
                                      (student) {
                                        final matchByDeviceName =
                                            student.bluetoothDeviceId ==
                                            device.rollNumber;
                                        final shortRollNumber =
                                            student.rollNumber.length > 4
                                                ? student.rollNumber.substring(
                                                  student.rollNumber.length - 4,
                                                )
                                                : student.rollNumber;
                                        final matchByRollNumber =
                                            device.rollNumber ==
                                            shortRollNumber;
                                        return matchByDeviceName ||
                                            matchByRollNumber;
                                      },
                                      orElse: () => _students.first,
                                    );

                                    return ListTile(
                                      dense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 4,
                                          ),
                                      leading: const Icon(
                                        Icons.bluetooth_connected,
                                        size: 18,
                                        color: Colors.green,
                                      ),
                                      title: Text(
                                        matchedStudent.name,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Roll: ${matchedStudent.rollNumber}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                            ),
                                          ),
                                          if (matchedStudent
                                              .bluetoothDeviceId
                                              .isNotEmpty)
                                            Text(
                                              'Device: ${matchedStudent.bluetoothDeviceId}',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                          Text(
                                            'Signal: ${device.rssi} dBm',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                      trailing: Icon(
                                        _detectedStudents.contains(
                                              device.rollNumber,
                                            )
                                            ? Icons.check_circle
                                            : Icons.radio_button_unchecked,
                                        size: 18,
                                        color:
                                            _detectedStudents.contains(
                                                  device.rollNumber,
                                                )
                                                ? Colors.green
                                                : Colors.grey,
                                      ),
                                    );
                                  }).toList(),
                            ),
                          ),
                        );
                      },
                    ),

                  const SizedBox(height: 8),

                  // Student List Header
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        const Text(
                          'Students',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$presentCount/$totalCount Present',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Student List - Scrollable with more space
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      itemCount: _attendanceRecords.length,
                      itemBuilder: (context, index) {
                        final record = _attendanceRecords[index];
                        final student = _students.firstWhere(
                          (s) => s.userId == record.studentId,
                        );
                        return _buildStudentCard(student, record);
                      },
                    ),
                  ),
                ],
              ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ElevatedButton.icon(
            onPressed: _finishAttendance,
            icon: const Icon(Icons.check),
            label: const Text('Finish Attendance'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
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

  Widget _buildStudentCard(StudentProfile student, AttendanceRecordV2 record) {
    final isPresent = record.status == 'present';

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      elevation: 1,
      color: isPresent ? Colors.green[50] : null,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: isPresent ? Colors.green : Colors.grey[300],
          child: Icon(
            isPresent ? Icons.check : Icons.person,
            color: isPresent ? Colors.white : Colors.grey[600],
            size: 18,
          ),
        ),
        title: Text(
          student.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            decoration: isPresent ? null : TextDecoration.none,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Roll No: ${student.rollNumber}',
              style: const TextStyle(fontSize: 12),
            ),
            if (student.bluetoothDeviceId.isNotEmpty)
              Row(
                children: [
                  Icon(Icons.bluetooth, size: 12, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      student.bluetoothDeviceId,
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (record.markingMethod == 'auto' && isPresent)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Auto',
                  style: TextStyle(fontSize: 9, color: Colors.blue),
                ),
              ),
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(
                isPresent ? Icons.close : Icons.check,
                color: isPresent ? Colors.red : Colors.green,
                size: 20,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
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
