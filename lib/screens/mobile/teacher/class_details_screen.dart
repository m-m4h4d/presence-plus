import 'package:flutter/material.dart';
import '../../../models/class_model.dart';
import '../../../models/student_profile.dart';
import '../../../services/class_service.dart';
import '../../../widgets/teacher_drawer.dart';
import 'take_attendance_screen.dart';
import 'add_students_screen.dart';
import 'class_attendance_history_screen.dart';

class ClassDetailsScreen extends StatefulWidget {
  final ClassModel classModel;

  const ClassDetailsScreen({super.key, required this.classModel});

  @override
  State<ClassDetailsScreen> createState() => _ClassDetailsScreenState();
}

class _ClassDetailsScreenState extends State<ClassDetailsScreen> {
  final ClassService _classService = ClassService();
  List<StudentProfile> _students = [];
  bool _isLoading = true;
  int _enrollmentCount = 0;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    setState(() => _isLoading = true);
    try {
      debugPrint('Loading students for class: ${widget.classModel.id}');
      final students = await _classService.getEnrolledStudents(
        widget.classModel.id,
      );
      final count = await _classService.getEnrollmentCount(
        widget.classModel.id,
      );

      debugPrint(
        'Loaded ${students.length} students, enrollment count: $count',
      );
      for (var student in students) {
        debugPrint('Student: ${student.name} (${student.rollNumber})');
      }

      setState(() {
        _students = students;
        _enrollmentCount = count;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      debugPrint('Error loading students: $e');
      debugPrint('Stack trace: $stackTrace');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading students: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _toggleEnrollment() async {
    try {
      await _classService.toggleEnrollment(
        widget.classModel.id,
        !widget.classModel.isEnrollmentOpen,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.classModel.isEnrollmentOpen
                  ? 'Enrollment closed'
                  : 'Enrollment opened',
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _removeStudent(StudentProfile student) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Remove Student'),
            content: Text('Remove ${student.name} from this class?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Remove'),
              ),
            ],
          ),
    );

    if (confirm == true) {
      try {
        await _classService.removeStudent(widget.classModel.id, student.userId);
        _loadStudents();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Student removed successfully'),
              backgroundColor: Colors.green,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.classModel.className),
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton(
            itemBuilder:
                (context) => [
                  PopupMenuItem(
                    value: 'toggle_enrollment',
                    child: Row(
                      children: [
                        Icon(
                          widget.classModel.isEnrollmentOpen
                              ? Icons.lock
                              : Icons.lock_open,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          widget.classModel.isEnrollmentOpen
                              ? 'Close Enrollment'
                              : 'Open Enrollment',
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'history',
                    child: Row(
                      children: [
                        Icon(Icons.history, size: 20),
                        SizedBox(width: 8),
                        Text('Attendance History'),
                      ],
                    ),
                  ),
                ],
            onSelected: (value) {
              if (value == 'toggle_enrollment') {
                _toggleEnrollment();
              } else if (value == 'history') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => ClassAttendanceHistoryScreen(
                          classModel: widget.classModel,
                        ),
                  ),
                );
              }
            },
          ),
        ],
      ),
      drawer: const TeacherDrawer(),
      body: Column(
        children: [
          // Class Info Card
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
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.classModel.courseCode,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.classModel.className,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color:
                            widget.classModel.isEnrollmentOpen
                                ? Colors.green
                                : Colors.grey[600],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        widget.classModel.isEnrollmentOpen ? 'OPEN' : 'CLOSED',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildInfoItem(Icons.group, widget.classModel.section),
                    const SizedBox(width: 16),
                    _buildInfoItem(
                      Icons.calendar_today,
                      widget.classModel.semester,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildInfoItem(Icons.school, widget.classModel.department),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.vpn_key,
                        color: Colors.white70,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Code: ',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      Text(
                        widget.classModel.enrollmentCode,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Share with students',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Stats Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Enrolled',
                    _enrollmentCount.toString(),
                    Icons.people,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStatCard(
                    'Capacity',
                    widget.classModel.maxStudents.toString(),
                    Icons.event_seat,
                    Colors.purple,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Students List Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Enrolled Students',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => AddStudentsScreen(
                              classModel: widget.classModel,
                            ),
                      ),
                    );
                    if (result == true) {
                      _loadStudents();
                    }
                  },
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),

          // Students List
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _students.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 80,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No students enrolled yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) => AddStudentsScreen(
                                        classModel: widget.classModel,
                                      ),
                                ),
                              );
                              if (result == true) {
                                _loadStudents();
                              }
                            },
                            icon: const Icon(Icons.person_add),
                            label: const Text('Add Students'),
                          ),
                        ],
                      ),
                    )
                    : RefreshIndicator(
                      onRefresh: _loadStudents,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _students.length,
                        itemBuilder: (context, index) {
                          final student = _students[index];
                          return _buildStudentCard(student);
                        },
                      ),
                    ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed:
                _isLoading
                    ? null
                    : () {
                      if (_students.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'No students enrolled yet. Add students first.',
                            ),
                            backgroundColor: Colors.orange,
                            duration: Duration(seconds: 3),
                          ),
                        );
                        return;
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (_) => TakeAttendanceScreen(
                                classModel: widget.classModel,
                              ),
                        ),
                      );
                    },
            icon: const Icon(Icons.bluetooth_searching),
            label: Text(
              _students.isEmpty ? 'Add Students First' : 'Take Attendance',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _students.isEmpty ? Colors.grey : Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white70, size: 16),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(color: Colors.white70, fontSize: 14)),
      ],
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: color.withValues(alpha: 0.8)),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(StudentProfile student) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.indigo[100],
          child: Text(
            student.name[0].toUpperCase(),
            style: TextStyle(
              color: Colors.indigo[600],
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          student.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('Roll No: ${student.rollNumber}'),
        trailing: IconButton(
          icon: const Icon(Icons.remove_circle, color: Colors.red),
          onPressed: () => _removeStudent(student),
          tooltip: 'Remove student',
        ),
      ),
    );
  }
}
