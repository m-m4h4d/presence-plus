import 'package:flutter/material.dart';
import 'dart:async';
import '../../../models/class_model.dart';
import '../../../models/student_profile.dart';
import '../../../models/attendance_record_v2.dart';
import '../../../services/class_service.dart';
import '../../../services/attendance_service.dart';
import '../../../services/teacher_broadcast_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'attendance_summary_screen.dart';

class TakeAttendanceScreen extends StatefulWidget {
  final ClassModel classModel;

  const TakeAttendanceScreen({super.key, required this.classModel});

  @override
  State<TakeAttendanceScreen> createState() => _TakeAttendanceScreenState();
}

class _TakeAttendanceScreenState extends State<TakeAttendanceScreen> {
  final TeacherBroadcastService _broadcastService = TeacherBroadcastService();

  List<StudentProfile> _students = [];
  List<AttendanceRecordV2> _attendanceRecords = [];
  bool _isLoading = true;
  bool _isBroadcasting = false;
  String? _sessionId;
  String? _sessionUuid;
  StreamSubscription? _attendanceSubscription;

  @override
  void initState() {
    super.initState();
    _loadStudentsAndCreateSession();
  }

  @override
  void dispose() {
    _attendanceSubscription?.cancel();
    _broadcastService.dispose();
    super.dispose();
  }

  Future<void> _loadStudentsAndCreateSession() async {
    setState(() => _isLoading = true);
    try {
      debugPrint('=== LOADING STUDENTS FOR ATTENDANCE ===');
      debugPrint('Class ID: ${widget.classModel.id}');
      debugPrint('Class Name: ${widget.classModel.className}');

      final students = await ClassService().getEnrolledStudents(
        widget.classModel.id,
      );
      debugPrint('Found ${students.length} enrolled students');

      for (var student in students) {
        debugPrint('Student: ${student.name} (${student.rollNumber})');
      }

      if (students.isEmpty) {
        debugPrint('❌ No students enrolled in this class');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No students enrolled in this class')),
          );
          Navigator.pop(context);
        }
        return;
      }

      debugPrint('Creating attendance session...');
      // Read this device's Bluetooth name — students will scan for it
      final teacherDeviceName = await _broadcastService.getAdapterName();
      debugPrint('Teacher BT name: "$teacherDeviceName"');

      // Create attendance session (saves teacherDeviceName to Firebase)
      final sessionData = await AttendanceService().createSession(
        classId: widget.classModel.id,
        className: widget.classModel.className,
        section: widget.classModel.section,
        teacherId: widget.classModel.teacherId,
        teacherName: widget.classModel.teacherName,
        students: students,
        teacherDeviceName: teacherDeviceName,
      );
      final sessionId = sessionData['id'];
      final sessionUuid = sessionData['sessionUuid'];
      debugPrint('Session created: $sessionId with UUID: $sessionUuid');

      debugPrint('Loading initial attendance records...');
      final records = await AttendanceService().getSessionRecords(sessionId);

      setState(() {
        _students = students;
        _sessionId = sessionId;
        _sessionUuid = sessionUuid;
        _attendanceRecords = records;
        _isLoading = false;
      });

      // Start listening to live updates
      _startListeningToAttendance();

      debugPrint('✅ Take Attendance screen ready');
      debugPrint('Students: ${_students.length}');
      debugPrint('Records: ${_attendanceRecords.length}');
    } catch (e, stackTrace) {
      debugPrint('❌ Error loading students: $e');
      debugPrint('Stack trace: $stackTrace');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _startListeningToAttendance() {
    if (_sessionId == null) return;

    _attendanceSubscription = FirebaseFirestore.instance
        .collection('attendance_sessions')
        .doc(_sessionId)
        .collection('records')
        .snapshots()
        .listen((snapshot) {
          final records =
              snapshot.docs
                  .map((doc) => AttendanceRecordV2.fromMap(doc.data(), doc.id))
                  .toList();

          setState(() {
            _attendanceRecords = records;
          });
        });
  }

  Future<void> _startBroadcastingSession() async {
    if (_sessionUuid == null) return;

    // Check Bluetooth
    if (!await _broadcastService.isBluetoothEnabled()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enable Bluetooth to start class session'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Request permissions
    final permissionsGranted = await _broadcastService.requestPermissions();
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

    final success = await _broadcastService.startBroadcasting(_sessionUuid!);

    if (success) {
      setState(() => _isBroadcasting = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Class Session Started! Students can now mark attendance.',
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to start broadcasting session'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _stopBroadcastingSession() async {
    await _broadcastService.stopBroadcasting();
    setState(() => _isBroadcasting = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Class Session Stopped.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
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

    await _stopBroadcastingSession();

    if (!mounted) return;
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
                    'Tap "Start Class Session" below to broadcast the class signal',
                  ),
                  _buildHelpStep(
                    '2',
                    'Tell students to tap "Scan & Mark Attendance" on their app',
                  ),
                  _buildHelpStep(
                    '3',
                    'Watch as students automatically appear as "Present" here',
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
                          '• This phone will advertise a unique class session UUID',
                        ),
                        const Text('• Students should be within 10 meters'),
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

                  // Broadcast Button - Compact
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed:
                            _isBroadcasting
                                ? _stopBroadcastingSession
                                : _startBroadcastingSession,
                        icon: Icon(
                          _isBroadcasting
                              ? Icons.stop
                              : Icons.bluetooth_connected,
                        ),
                        label: Text(
                          _isBroadcasting
                              ? 'Stop Class Session'
                              : 'Start Class Session',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _isBroadcasting ? Colors.red : Colors.blue[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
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
