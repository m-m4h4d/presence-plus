import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/class_model.dart';
import '../../../models/student_profile.dart';
import '../../../services/class_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BrowseClassesScreen extends StatefulWidget {
  const BrowseClassesScreen({super.key});

  @override
  State<BrowseClassesScreen> createState() => _BrowseClassesScreenState();
}

class _BrowseClassesScreenState extends State<BrowseClassesScreen> {
  final ClassService _classService = ClassService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _codeController = TextEditingController();

  List<ClassModel> _openClasses = [];
  Set<String> _enrolledClassIds = {};
  bool _isLoading = true;
  bool _isEnrolling = false;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _loadClasses() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        debugPrint('Loading classes for student: ${user.uid}');

        // Get open classes
        final openClasses = await _classService.getOpenClasses();
        debugPrint('Found ${openClasses.length} open classes');
        for (var cls in openClasses) {
          debugPrint(
            'Open class: ${cls.className} (${cls.id}) - Enrollment: ${cls.isEnrollmentOpen}',
          );
        }

        // Get student's enrolled classes
        final enrolledClasses = await _classService.getStudentClasses(user.uid);
        final enrolledIds = enrolledClasses.map((c) => c.id).toSet();
        debugPrint('Student enrolled in ${enrolledIds.length} classes');

        setState(() {
          _openClasses = openClasses;
          _enrolledClassIds = enrolledIds;
          _isLoading = false;
        });
      } else {
        debugPrint('No user logged in');
        setState(() => _isLoading = false);
      }
    } catch (e, stackTrace) {
      debugPrint('Error loading classes: $e');
      debugPrint('Stack trace: $stackTrace');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading classes: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _enrollWithCode() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter enrollment code')),
      );
      return;
    }

    setState(() => _isEnrolling = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');

      debugPrint('Enrolling with code: $code for user: ${user.uid}');

      // Get student profile
      final studentDoc =
          await _firestore.collection('students').doc(user.uid).get();
      if (!studentDoc.exists) throw Exception('Student profile not found');

      final student = StudentProfile.fromMap(studentDoc.data()!);
      debugPrint('Student profile: ${student.name} (${student.rollNumber})');

      await _classService.enrollWithCode(
        enrollmentCode: code,
        studentId: user.uid,
        studentName: student.name,
        studentEmail: student.email,
        rollNumber: student.rollNumber,
      );

      debugPrint('Successfully enrolled in class');

      if (mounted) {
        _codeController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Successfully enrolled in class!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        _loadClasses();
      }
    } catch (e, stackTrace) {
      debugPrint('Error enrolling: $e');
      debugPrint('Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      setState(() => _isEnrolling = false);
    }
  }

  Future<void> _enrollInClass(ClassModel classModel) async {
    // Show dialog to ask for enrollment code
    String? code;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final codeController = TextEditingController();

        return AlertDialog(
          title: const Text('Enter Enrollment Code'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enrolling in: ${classModel.className}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                '${classModel.courseCode} • ${classModel.section}',
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: codeController,
                decoration: InputDecoration(
                  labelText: 'Enrollment Code',
                  hintText: 'Enter 6-digit code',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.vpn_key),
                ),
                textCapitalization: TextCapitalization.characters,
                maxLength: 6,
                autofocus: true,
              ),
              const SizedBox(height: 8),
              Text(
                'Ask your teacher for the enrollment code',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                code = codeController.text.trim().toUpperCase();
                Navigator.of(dialogContext).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo[600],
                foregroundColor: Colors.white,
              ),
              child: const Text('Enroll'),
            ),
          ],
        );
      },
    );

    // User cancelled
    if (result != true || code == null) {
      return;
    }

    if (code!.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter enrollment code'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Verify the code matches the class
    if (code != classModel.enrollmentCode) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid enrollment code for this class'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Perform enrollment
    _performEnrollment(classModel);
  }

  Future<void> _performEnrollment(ClassModel classModel) async {
    if (!mounted) return;

    setState(() => _isEnrolling = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');

      final studentDoc =
          await _firestore.collection('students').doc(user.uid).get();
      if (!studentDoc.exists) throw Exception('Student profile not found');

      final student = StudentProfile.fromMap(studentDoc.data()!);

      await _classService.enrollStudent(
        classId: classModel.id,
        studentId: user.uid,
        studentName: student.name,
        studentEmail: student.email,
        rollNumber: student.rollNumber,
      );

      if (!mounted) return;

      setState(() => _isEnrolling = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully enrolled in ${classModel.className}!'),
          backgroundColor: Colors.green,
        ),
      );

      // Reload classes
      _loadClasses();
    } catch (e) {
      if (!mounted) return;

      setState(() => _isEnrolling = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _diagnoseFirestore() async {
    debugPrint('=== FIRESTORE DIAGNOSTIC ===');
    try {
      // Check all classes without any filter
      final allClassesSnapshot = await _firestore.collection('classes').get();
      debugPrint(
        'Total classes in Firestore: ${allClassesSnapshot.docs.length}',
      );

      for (var doc in allClassesSnapshot.docs) {
        final data = doc.data();
        debugPrint('---');
        debugPrint('Class ID: ${doc.id}');
        debugPrint('Class Name: ${data['className']}');
        debugPrint('Course Code: ${data['courseCode']}');
        debugPrint('Enrollment Code: ${data['enrollmentCode']}');
        debugPrint(
          'isEnrollmentOpen: ${data['isEnrollmentOpen']} (type: ${data['isEnrollmentOpen'].runtimeType})',
        );
        debugPrint('teacherId: ${data['teacherId']}');
        debugPrint('createdAt: ${data['createdAt']}');
      }

      // Check classes with isEnrollmentOpen = true
      final openClassesSnapshot =
          await _firestore
              .collection('classes')
              .where('isEnrollmentOpen', isEqualTo: true)
              .get();
      debugPrint('---');
      debugPrint(
        'Classes with isEnrollmentOpen==true: ${openClassesSnapshot.docs.length}',
      );

      // Check current user
      final user = FirebaseAuth.instance.currentUser;
      debugPrint('---');
      debugPrint('Current user ID: ${user?.uid}');
      debugPrint('Current user email: ${user?.email}');

      debugPrint('=== END DIAGNOSTIC ===');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Found ${allClassesSnapshot.docs.length} total classes, ${openClassesSnapshot.docs.length} open. Check console.',
            ),
            backgroundColor: Colors.blue,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('Diagnostic error: $e');
      debugPrint('Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Diagnostic error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Browse Classes'),
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
        actions: [
          // Diagnostic button
          IconButton(
            icon: const Icon(Icons.bug_report),
            onPressed: _diagnoseFirestore,
            tooltip: 'Run diagnostic',
          ),
          // Debug button to fix existing classes
          IconButton(
            icon: const Icon(Icons.build),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              messenger.showSnackBar(
                const SnackBar(content: Text('Fixing existing classes...')),
              );
              await _classService.fixExistingClasses();

              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Classes fixed! Refreshing...'),
                  backgroundColor: Colors.green,
                ),
              );
              if (mounted) {
                _loadClasses();
              }
            },
            tooltip: 'Fix existing classes',
          ),
        ],
      ),
      body: Column(
        children: [
          // Enrollment Code Input
          Container(
            margin: const EdgeInsets.all(16),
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
                    Icon(Icons.vpn_key, color: Colors.blue[700]),
                    const SizedBox(width: 8),
                    Text(
                      'Have an enrollment code?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[700],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        decoration: InputDecoration(
                          hintText: 'Enter 6-digit code',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 6,
                        buildCounter:
                            (
                              context, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _isEnrolling ? null : _enrollWithCode,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[700],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                      ),
                      child:
                          _isEnrolling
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
                              : const Text('Join'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Available Classes List
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.class_, color: Colors.grey[700]),
                const SizedBox(width: 8),
                const Text(
                  'Available Classes',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _openClasses.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.class_, size: 80, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'No classes available',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Use enrollment code to join a class',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    )
                    : RefreshIndicator(
                      onRefresh: _loadClasses,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _openClasses.length,
                        itemBuilder: (context, index) {
                          final classModel = _openClasses[index];
                          final isEnrolled = _enrolledClassIds.contains(
                            classModel.id,
                          );
                          return _buildClassCard(classModel, isEnrolled);
                        },
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassCard(ClassModel classModel, bool isEnrolled) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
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
                if (isEnrolled)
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
            if (!isEnrolled) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      _isEnrolling ? null : () => _enrollInClass(classModel),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Enroll'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo[600],
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
