import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/class_model.dart';
import '../../../models/student_profile.dart';
import '../../../services/class_service.dart';

class AddStudentsScreen extends StatefulWidget {
  final ClassModel classModel;

  const AddStudentsScreen({super.key, required this.classModel});

  @override
  State<AddStudentsScreen> createState() => _AddStudentsScreenState();
}

class _AddStudentsScreenState extends State<AddStudentsScreen> {
  final ClassService _classService = ClassService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();

  List<StudentProfile> _allStudents = [];
  List<StudentProfile> _filteredStudents = [];
  Set<String> _enrolledStudentIds = {};
  final Set<String> _selectedStudentIds = {};
  bool _isLoading = true;
  bool _isAdding = false;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStudents() async {
    setState(() => _isLoading = true);
    try {
      // Get all students
      final studentsSnapshot = await _firestore.collection('students').get();
      final allStudents =
          studentsSnapshot.docs
              .map((doc) => StudentProfile.fromMap(doc.data()))
              .toList();

      // Get enrolled students
      final enrolledStudents = await _classService.getEnrolledStudents(
        widget.classModel.id,
      );
      final enrolledIds = enrolledStudents.map((s) => s.userId).toSet();

      setState(() {
        _allStudents = allStudents;
        _filteredStudents =
            allStudents.where((s) => !enrolledIds.contains(s.userId)).toList();
        _enrolledStudentIds = enrolledIds;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _filterStudents(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredStudents =
            _allStudents
                .where((s) => !_enrolledStudentIds.contains(s.userId))
                .toList();
      } else {
        _filteredStudents =
            _allStudents
                .where(
                  (s) =>
                      !_enrolledStudentIds.contains(s.userId) &&
                      (s.name.toLowerCase().contains(query.toLowerCase()) ||
                          s.rollNumber.toLowerCase().contains(
                            query.toLowerCase(),
                          ) ||
                          s.email.toLowerCase().contains(query.toLowerCase())),
                )
                .toList();
      }
    });
  }

  Future<void> _addSelectedStudents() async {
    if (_selectedStudentIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one student')),
      );
      return;
    }

    setState(() => _isAdding = true);
    try {
      int successCount = 0;
      int failCount = 0;

      for (var studentId in _selectedStudentIds) {
        try {
          final student = _allStudents.firstWhere((s) => s.userId == studentId);
          await _classService.enrollStudent(
            classId: widget.classModel.id,
            studentId: student.userId,
            studentName: student.name,
            studentEmail: student.email,
            rollNumber: student.rollNumber,
          );
          successCount++;
        } catch (e) {
          failCount++;
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Added $successCount student(s)${failCount > 0 ? ', $failCount failed' : ''}',
            ),
            backgroundColor: failCount > 0 ? Colors.orange : Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      setState(() => _isAdding = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Students'),
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
        actions: [
          if (_selectedStudentIds.isNotEmpty)
            TextButton(
              onPressed: _isAdding ? null : _addSelectedStudents,
              child: Text(
                'Add (${_selectedStudentIds.length})',
                style: const TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name, roll number, or email',
                prefixIcon: const Icon(Icons.search),
                suffixIcon:
                    _searchController.text.isNotEmpty
                        ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _filterStudents('');
                          },
                        )
                        : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: _filterStudents,
            ),
          ),

          // Students List
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredStudents.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.person_search,
                            size: 80,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchController.text.isEmpty
                                ? 'All students are already enrolled'
                                : 'No students found',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                    : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredStudents.length,
                      itemBuilder: (context, index) {
                        final student = _filteredStudents[index];
                        final isSelected = _selectedStudentIds.contains(
                          student.userId,
                        );

                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          color: isSelected ? Colors.indigo[50] : null,
                          child: CheckboxListTile(
                            value: isSelected,
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selectedStudentIds.add(student.userId);
                                } else {
                                  _selectedStudentIds.remove(student.userId);
                                }
                              });
                            },
                            secondary: CircleAvatar(
                              backgroundColor:
                                  isSelected
                                      ? Colors.indigo[600]
                                      : Colors.grey[300],
                              child: Text(
                                student.name[0].toUpperCase(),
                                style: TextStyle(
                                  color:
                                      isSelected
                                          ? Colors.white
                                          : Colors.grey[600],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              student.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Roll No: ${student.rollNumber}'),
                                Text(
                                  student.email,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
      bottomNavigationBar:
          _selectedStudentIds.isEmpty
              ? null
              : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    onPressed: _isAdding ? null : _addSelectedStudents,
                    icon:
                        _isAdding
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                            : const Icon(Icons.person_add),
                    label: Text(
                      _isAdding
                          ? 'Adding...'
                          : 'Add ${_selectedStudentIds.length} Student(s)',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo[600],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ),
    );
  }
}
