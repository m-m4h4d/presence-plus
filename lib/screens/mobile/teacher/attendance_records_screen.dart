import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../../models/class_model.dart';
import '../../../models/attendance_session.dart';
import '../../../services/class_service.dart';
import '../../../services/attendance_service.dart';
import '../../../widgets/teacher_drawer.dart';
import 'attendance_summary_screen.dart';

class AttendanceRecordsScreen extends StatefulWidget {
  const AttendanceRecordsScreen({super.key});

  @override
  State<AttendanceRecordsScreen> createState() =>
      _AttendanceRecordsScreenState();
}

class _AttendanceRecordsScreenState extends State<AttendanceRecordsScreen> {
  final ClassService _classService = ClassService();
  final AttendanceService _attendanceService = AttendanceService();

  List<ClassModel> _classes = [];
  Map<String, List<AttendanceSession>> _classSessions = {};
  bool _isLoading = true;
  String? _selectedClassId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload data when screen becomes visible again
    if (mounted && !_isLoading) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final classes = await _classService.getTeacherClasses(user.uid);

        // Load sessions for each class
        Map<String, List<AttendanceSession>> sessions = {};
        for (var classModel in classes) {
          final classSessions = await _attendanceService
              .getClassAttendanceHistory(classModel.id);
          sessions[classModel.id] = classSessions;
        }

        setState(() {
          _classes = classes;
          _classSessions = sessions;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  int _getTotalSessions() {
    return _classSessions.values.fold(
      0,
      (sum, sessions) => sum + sessions.length,
    );
  }

  Future<void> _confirmDeleteSession(AttendanceSession session) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Session'),
        content: const Text('Are you sure you want to delete this attendance session? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        await _attendanceService.deleteSession(session.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Session deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
        await _loadData();
      } catch (e) {
        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting session: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredClasses =
        _selectedClassId == null
            ? _classes
            : _classes.where((c) => c.id == _selectedClassId).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Records'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
      ),
      drawer: const TeacherDrawer(),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  // Stats Card
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue[600]!, Colors.blue[400]!],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(
                          'Classes',
                          _classes.length.toString(),
                          Icons.class_,
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                        _buildStatItem(
                          'Sessions',
                          _getTotalSessions().toString(),
                          Icons.event_note,
                        ),
                      ],
                    ),
                  ),

                  // Filter Dropdown
                  if (_classes.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String?>(
                            value: _selectedClassId,
                            isExpanded: true,
                            hint: const Text('All Classes'),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('All Classes'),
                              ),
                              ..._classes.map((classModel) {
                                return DropdownMenuItem<String?>(
                                  value: classModel.id,
                                  child: Text(
                                    '${classModel.className} (${classModel.section})',
                                  ),
                                );
                              }),
                            ],
                            onChanged: (value) {
                              setState(() => _selectedClassId = value);
                            },
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 16),

                  // Records List
                  Expanded(
                    child:
                        _classes.isEmpty
                            ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.history,
                                    size: 80,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No attendance records yet',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Create classes and take attendance',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                ],
                              ),
                            )
                            : RefreshIndicator(
                              onRefresh: _loadData,
                              child: ListView.builder(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                itemCount: filteredClasses.length,
                                itemBuilder: (context, index) {
                                  final classModel = filteredClasses[index];
                                  final sessions =
                                      _classSessions[classModel.id] ?? [];
                                  return _buildClassCard(classModel, sessions);
                                },
                              ),
                            ),
                  ),
                ],
              ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildClassCard(
    ClassModel classModel,
    List<AttendanceSession> sessions,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue[100],
          child: Text(
            classModel.courseCode.substring(0, 2).toUpperCase(),
            style: TextStyle(
              color: Colors.blue[700],
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        title: Text(
          classModel.className,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${classModel.section} • ${sessions.length} sessions'),
        children:
            sessions.isEmpty
                ? [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'No attendance sessions yet',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ]
                : sessions
                    .map((session) => _buildSessionTile(session))
                    .toList(),
      ),
    );
  }

  Widget _buildSessionTile(AttendanceSession session) {
    final attendancePercentage =
        session.totalStudents > 0
            ? (session.presentCount / session.totalStudents) * 100
            : 0.0;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color:
              attendancePercentage >= 75
                  ? Colors.green[100]
                  : Colors.orange[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          Icons.event_note,
          color:
              attendancePercentage >= 75
                  ? Colors.green[700]
                  : Colors.orange[700],
          size: 20,
        ),
      ),
      title: Text(
        DateFormat('EEEE, MMM d, yyyy').format(session.startTime),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            DateFormat('HH:mm').format(session.startTime),
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                'Present: ${session.presentCount}/${session.totalStudents}',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(width: 8),
              Text(
                '${attendancePercentage.toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color:
                      attendancePercentage >= 75 ? Colors.green : Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
            onPressed: () => _confirmDeleteSession(session),
            tooltip: 'Delete session',
          ),
          const Icon(Icons.arrow_forward_ios, size: 16),
        ],
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AttendanceSummaryScreen(sessionId: session.id),
          ),
        );
      },
    );
  }
}
