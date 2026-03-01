import 'package:flutter/material.dart';
import '../../../services/class_service.dart';
import '../../../services/auth_service.dart';
import '../../../models/class_model.dart';

class EnrollClassScreen extends StatefulWidget {
  const EnrollClassScreen({super.key});

  @override
  State<EnrollClassScreen> createState() => _EnrollClassScreenState();
}

class _EnrollClassScreenState extends State<EnrollClassScreen> {
  final _codeController = TextEditingController();
  List<ClassModel> _enrolledClasses = [];
  List<ClassModel> _availableClasses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final user = AuthService().currentUser;
      if (user != null) {
        final enrolled = await ClassService().getStudentClasses(user.uid);
        final available = await ClassService().getOpenClasses();
        
        // Filter out already enrolled classes
        final enrolledIds = enrolled.map((c) => c.id).toSet();
        final filteredAvailable = available.where((c) => !enrolledIds.contains(c.id)).toList();
        
        setState(() {
          _enrolledClasses = enrolled;
          _availableClasses = filteredAvailable;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading classes: $e')),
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

    try {
      final user = AuthService().currentUser;
      if (user == null) throw Exception('Not logged in');

      await ClassService().enrollStudent(user.uid, code);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Successfully enrolled!'),
            backgroundColor: Colors.green,
          ),
        );
        _codeController.clear();
        _loadData();
      }
    } catch (e) {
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

  Future<void> _showEnrollmentCodeDialog(ClassModel classModel) async {
    final codeController = TextEditingController();
    
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _EnrollmentCodeDialog(
        classModel: classModel,
        codeController: codeController,
        onEnrollSuccess: () {
          if (mounted) {
            _loadData();
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enroll in Classes'),
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Enroll with Code Section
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
                          const Row(
                            children: [
                              Icon(Icons.vpn_key, color: Colors.white),
                              SizedBox(width: 8),
                              Text(
                                'Have an Enrollment Code?',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _codeController,
                            decoration: InputDecoration(
                              hintText: 'Enter 6-character code',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              prefixIcon: const Icon(Icons.code),
                            ),
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 6,
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _enrollWithCode,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.indigo[600],
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'Enroll',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // My Classes Section
                    if (_enrolledClasses.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'My Classes (${_enrolledClasses.length})',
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
                        itemCount: _enrolledClasses.length,
                        itemBuilder: (context, index) {
                          final classModel = _enrolledClasses[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.green[100],
                                child: Icon(Icons.check, color: Colors.green[700]),
                              ),
                              title: Text(
                                classModel.className,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                '${classModel.section} • ${classModel.semester}\n${classModel.teacherName}',
                              ),
                              isThreeLine: true,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                    ] else ...[
                      // No classes enrolled message
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            Icon(Icons.school_outlined, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'No classes enrolled yet',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Browse available classes below or enter an enrollment code',
                              style: TextStyle(color: Colors.grey[500]),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Available Classes Section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Available Classes (${_availableClasses.length})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    _availableClasses.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              children: [
                                Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                                const SizedBox(height: 16),
                                Text(
                                  'No available classes',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Use enrollment code above to join a class',
                                  style: TextStyle(color: Colors.grey[500]),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _availableClasses.length,
                            itemBuilder: (context, index) {
                              final classModel = _availableClasses[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.blue[100],
                                    child: Icon(Icons.class_, color: Colors.blue[700]),
                                  ),
                                  title: Text(
                                    classModel.className,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    '${classModel.section} • ${classModel.semester}\n${classModel.teacherName}',
                                  ),
                                  isThreeLine: true,
                                  trailing: ElevatedButton(
                                    onPressed: () => _showEnrollmentCodeDialog(classModel),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.indigo[600],
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text('Join'),
                                  ),
                                ),
                              );
                            },
                          ),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }
}


// Separate stateful widget for enrollment dialog to avoid setState issues
class _EnrollmentCodeDialog extends StatefulWidget {
  final ClassModel classModel;
  final TextEditingController codeController;
  final VoidCallback onEnrollSuccess;

  const _EnrollmentCodeDialog({
    required this.classModel,
    required this.codeController,
    required this.onEnrollSuccess,
  });

  @override
  State<_EnrollmentCodeDialog> createState() => _EnrollmentCodeDialogState();
}

class _EnrollmentCodeDialogState extends State<_EnrollmentCodeDialog> {
  bool _isEnrolling = false;

  Future<void> _handleEnroll() async {
    // Prevent multiple simultaneous enrollments
    if (_isEnrolling) return;

    final code = widget.codeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter enrollment code')),
      );
      return;
    }

    // Verify the code matches the class
    if (code != widget.classModel.enrollmentCode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Incorrect enrollment code for this class'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isEnrolling = true;
    });

    try {
      final user = AuthService().currentUser;
      if (user == null) throw Exception('Not logged in');

      await ClassService().enrollStudent(user.uid, code);
      
      widget.codeController.dispose();
      
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Enrolled in ${widget.classModel.className}!'),
            backgroundColor: Colors.green,
          ),
        );
        widget.onEnrollSuccess();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isEnrolling = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.vpn_key, color: Colors.indigo[600]),
          const SizedBox(width: 8),
          const Text('Enter Enrollment Code'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Class: ${widget.classModel.className}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(
            'Section: ${widget.classModel.section}',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: widget.codeController,
            decoration: InputDecoration(
              labelText: 'Enrollment Code',
              hintText: 'Enter 6-character code',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.code),
              enabled: !_isEnrolling,
            ),
            textCapitalization: TextCapitalization.characters,
            maxLength: 6,
            autofocus: true,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber[200]!),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.amber[700], size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Ask your teacher for the enrollment code',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isEnrolling ? null : () {
            widget.codeController.dispose();
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isEnrolling ? null : _handleEnroll,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.indigo[600],
            foregroundColor: Colors.white,
          ),
          child: _isEnrolling
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text('Enroll'),
        ),
      ],
    );
  }
}
