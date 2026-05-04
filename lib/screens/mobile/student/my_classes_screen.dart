import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/class_model.dart';
import '../../../services/class_service.dart';
import 'student_broadcast_screen.dart';

class MyClassesScreen extends StatefulWidget {
  const MyClassesScreen({super.key});

  @override
  State<MyClassesScreen> createState() => _MyClassesScreenState();
}

class _MyClassesScreenState extends State<MyClassesScreen> {
  final ClassService _classService = ClassService();
  List<ClassModel> _myClasses = [];
  Map<String, int> _attendanceCounts = {}; // classId -> present count
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final classes = await _classService.getStudentClasses(user.uid);

        // Load attendance counts for each class
        final attendanceCounts = <String, int>{};
        for (final classModel in classes) {
          final count = await _getAttendanceCount(classModel.id, user.uid);
          attendanceCounts[classModel.id] = count;
        }

        setState(() {
          _myClasses = classes;
          _attendanceCounts = attendanceCounts;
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

  Future<int> _getAttendanceCount(String classId, String studentId) async {
    try {
      // Get all attendance sessions for this class
      final sessionsSnapshot =
          await FirebaseFirestore.instance
              .collection('attendance_sessions')
              .where('classId', isEqualTo: classId)
              .where('status', isEqualTo: 'completed')
              .get();

      int presentCount = 0;

      // For each session, check if student was marked present
      for (final sessionDoc in sessionsSnapshot.docs) {
        final recordSnapshot =
            await FirebaseFirestore.instance
                .collection('attendance_sessions')
                .doc(sessionDoc.id)
                .collection('records')
                .where('studentId', isEqualTo: studentId)
                .where('status', isEqualTo: 'present')
                .get();

        if (recordSnapshot.docs.isNotEmpty) {
          presentCount++;
        }
      }

      return presentCount;
    } catch (e) {
      debugPrint('Error getting attendance count: $e');
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Classes'),
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _myClasses.isEmpty
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.class_, size: 80, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'No classes enrolled yet',
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Browse classes to enroll',
                      style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                    ),
                  ],
                ),
              )
              : RefreshIndicator(
                onRefresh: _loadClasses,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _myClasses.length,
                  itemBuilder: (context, index) {
                    final classModel = _myClasses[index];
                    return _buildClassCard(classModel);
                  },
                ),
              ),
    );
  }

  Widget _buildClassCard(ClassModel classModel) {
    final presentCount = _attendanceCounts[classModel.id] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                        classModel.className,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${classModel.courseCode} • ${classModel.section}',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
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
                    color: Colors.green[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'ENROLLED',
                    style: TextStyle(
                      color: Colors.green[700],
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.person, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  classModel.teacherName,
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
                const SizedBox(width: 16),
                Icon(Icons.school, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  classModel.department,
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  classModel.semester,
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.check_circle, size: 20, color: Colors.green[600]),
                const SizedBox(width: 8),
                Text(
                  'Present: ',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '$presentCount ${presentCount == 1 ? 'class' : 'classes'}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.green[700],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => StudentBroadcastScreen(classModel: classModel),
                    ),
                  );
                },
                icon: const Icon(Icons.bluetooth),
                label: const Text('Mark Attendance'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[600],
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
