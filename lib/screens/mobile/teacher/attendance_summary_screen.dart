import 'package:flutter/material.dart';
import 'package:csv/csv.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import '../../../models/attendance_session.dart';
import '../../../models/attendance_record.dart';
import '../../../services/attendance_service.dart';

class AttendanceSummaryScreen extends StatefulWidget {
  final String sessionId;

  const AttendanceSummaryScreen({super.key, required this.sessionId});

  @override
  State<AttendanceSummaryScreen> createState() => _AttendanceSummaryScreenState();
}

class _AttendanceSummaryScreenState extends State<AttendanceSummaryScreen> {
  AttendanceSession? _session;
  List<AttendanceRecord> _records = [];
  bool _isLoading = true;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final session = await AttendanceService().getSession(widget.sessionId);
      final records = await AttendanceService().getSessionRecords(widget.sessionId);

      setState(() {
        _session = session;
        _records = records;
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

  Future<void> _exportToExcel() async {
    if (_session == null || _records.isEmpty) return;

    setState(() => _isExporting = true);

    try {
      // Prepare CSV data
      List<List<dynamic>> rows = [];
      
      // Header with session info
      rows.add(['Attendance Report']);
      rows.add(['Class', _session!.className]);
      rows.add(['Section', _session!.section]);
      rows.add(['Date', DateFormat('dd MMM yyyy').format(_session!.sessionDate)]);
      rows.add(['Time', DateFormat('hh:mm a').format(_session!.startTime)]);
      rows.add(['Teacher', _session!.teacherName]);
      rows.add([]);
      
      // Summary
      rows.add(['Summary']);
      rows.add(['Total Students', _session!.totalStudents]);
      rows.add(['Present', _session!.presentCount]);
      rows.add(['Absent', _session!.absentCount]);
      rows.add(['Attendance %', '${((_session!.presentCount / _session!.totalStudents) * 100).toStringAsFixed(1)}%']);
      rows.add([]);
      
      // Student details header
      rows.add(['Sr.', 'Roll Number', 'Name', 'Status', 'Marked By', 'Time']);
      
      // Student records
      int sr = 1;
      for (var record in _records) {
        rows.add([
          sr++,
          record.rollNumber,
          record.studentName,
          record.status.toUpperCase(),
          record.markingMethod == 'auto' ? 'Auto-Detected' : 'Manual',
          record.markedAt != null ? DateFormat('hh:mm a').format(record.markedAt!) : '-',
        ]);
      }

      // Convert to CSV
      String csv = const ListToCsvConverter().convert(rows);

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'Attendance_${_session!.className}_${_session!.section}_${DateFormat('yyyyMMdd_HHmmss').format(_session!.sessionDate)}.csv';
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(csv);

      // Share the file
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Attendance Report - ${_session!.className}',
        text: 'Attendance report for ${_session!.className} (${_session!.section}) on ${DateFormat('dd MMM yyyy').format(_session!.sessionDate)}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Attendance exported successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export error: $e')),
        );
      }
    } finally {
      setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Attendance Summary'),
          backgroundColor: Colors.indigo[600],
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_session == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Attendance Summary'),
          backgroundColor: Colors.indigo[600],
          foregroundColor: Colors.white,
        ),
        body: const Center(child: Text('Session not found')),
      );
    }

    final presentRecords = _records.where((r) => r.status == 'present').toList();
    final absentRecords = _records.where((r) => r.status == 'absent').toList();
    final attendancePercentage = (_session!.presentCount / _session!.totalStudents) * 100;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Summary'),
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.file_download),
            onPressed: _isExporting ? null : _exportToExcel,
            tooltip: 'Export to Excel',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Session Info Card
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.indigo[600]!, Colors.indigo[400]!],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _session!.className,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${_session!.section} • ${DateFormat('dd MMM yyyy, hh:mm a').format(_session!.sessionDate)}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn('Total', _session!.totalStudents.toString(), Icons.people),
                      _buildStatColumn('Present', _session!.presentCount.toString(), Icons.check_circle),
                      _buildStatColumn('Absent', _session!.absentCount.toString(), Icons.cancel),
                      _buildStatColumn('Rate', '${attendancePercentage.toStringAsFixed(0)}%', Icons.percent),
                    ],
                  ),
                ],
              ),
            ),

            // Present Students
            if (presentRecords.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Present (${presentRecords.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: presentRecords.length,
                itemBuilder: (context, index) {
                  final record = presentRecords[index];
                  return Card(
                    color: Colors.green[50],
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.green,
                        child: Icon(Icons.check, color: Colors.white),
                      ),
                      title: Text(record.studentName),
                      subtitle: Text(record.rollNumber),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: record.markingMethod == 'auto' ? Colors.blue[100] : Colors.orange[100],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              record.markingMethod == 'auto' ? 'Auto' : 'Manual',
                              style: TextStyle(
                                fontSize: 10,
                                color: record.markingMethod == 'auto' ? Colors.blue : Colors.orange,
                              ),
                            ),
                          ),
                          if (record.markedAt != null)
                            Text(
                              DateFormat('hh:mm a').format(record.markedAt!),
                              style: const TextStyle(fontSize: 10),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],

            // Absent Students
            if (absentRecords.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Absent (${absentRecords.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: absentRecords.length,
                itemBuilder: (context, index) {
                  final record = absentRecords[index];
                  return Card(
                    color: Colors.red[50],
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.red[300],
                        child: const Icon(Icons.close, color: Colors.white),
                      ),
                      title: Text(record.studentName),
                      subtitle: Text(record.rollNumber),
                    ),
                  );
                },
              ),
            ],

            const SizedBox(height: 80),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isExporting ? null : _exportToExcel,
        backgroundColor: Colors.green,
        icon: _isExporting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.file_download),
        label: Text(_isExporting ? 'Exporting...' : 'Export to Excel'),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}
