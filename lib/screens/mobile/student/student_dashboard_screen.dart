import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import '../../../services/auth_service.dart';
import '../../../services/student_profile_service.dart';
import '../../../services/class_service.dart';
import '../../../models/student_profile.dart';
import '../role_selection_screen.dart';
import 'browse_classes_screen.dart';
import 'my_classes_screen.dart';
import 'student_profile_screen.dart';
import '../../settings_screen.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  final ClassService _classService = ClassService();
  StudentProfile? _profile;
  int _classCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final profile = await StudentProfileService().getProfile(user.uid);
        final classes = await _classService.getStudentClasses(user.uid);

        setState(() {
          _profile = profile;
          _classCount = classes.length;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    // Capture navigator reference BEFORE any async operations
    final navigator = Navigator.of(context, rootNavigator: true);

    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Logout'),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Logout'),
              ),
            ],
          ),
    );

    if (confirm == true) {
      try {
        debugPrint('Logging out...');

        // Sign out from Firebase
        await AuthService().signOut();
        debugPrint('Sign out successful');

        // Navigate using the captured navigator reference
        debugPrint('Navigating to role selection screen...');
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
          (route) => false,
        );
        debugPrint('Navigation complete');
      } catch (e) {
        debugPrint('Error during logout: $e');
      }
    }
  }

  Widget _buildDrawer(BuildContext context, User? user) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue[600]!, Colors.blue[400]!],
              ),
            ),
            margin: const EdgeInsets.only(bottom: 8),
            currentAccountPicture: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: StreamBuilder<DocumentSnapshot>(
                stream: user != null
                    ? FirebaseFirestore.instance
                        .collection('students')
                        .doc(user.uid)
                        .snapshots()
                    : const Stream.empty(),
                builder: (context, snapshot) {
                  MemoryImage? avatarImage;
                  if (snapshot.hasData && snapshot.data!.exists) {
                    final base64Str = (snapshot.data!.data()
                        as Map<String, dynamic>?)?['profileImageBase64'] as String?;
                    if (base64Str != null && base64Str.isNotEmpty) {
                      try {
                        avatarImage = MemoryImage(base64Decode(base64Str));
                      } catch (_) {}
                    }
                  }

                  return CircleAvatar(
                    radius: 25,
                    backgroundColor: Colors.white,
                    backgroundImage: avatarImage,
                    child: avatarImage == null
                        ? Text(
                            (_profile?.name.isNotEmpty == true
                                    ? _profile!.name[0]
                                    : user?.email?[0] ?? 'S')
                                .toUpperCase(),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[600],
                            ),
                          )
                        : null,
                  );
                },
              ),
            ),
            accountName: Text(
              _profile?.name ?? 'Student',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            accountEmail: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user?.email ?? '', style: const TextStyle(fontSize: 14)),
                if (_profile != null)
                  Text(
                    'Roll No: ${_profile!.rollNumber}',
                    style: const TextStyle(fontSize: 12),
                  ),
              ],
            ),
          ),
          ListTile(
            leading: Icon(Icons.dashboard, color: Colors.blue[600]),
            title: const Text('Dashboard'),
            onTap: () {
              Navigator.pop(context);
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.class_, color: Colors.blue[600]),
            title: const Text('My Classes'),
            subtitle: const Text('View enrolled classes'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MyClassesScreen()),
              ).then((_) => _loadData());
            },
          ),
          ListTile(
            leading: Icon(Icons.search, color: Colors.green[600]),
            title: const Text('Browse Classes'),
            subtitle: const Text('Find and enroll in classes'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BrowseClassesScreen()),
              ).then((_) => _loadData());
            },
          ),
          ListTile(
            leading: Icon(Icons.bluetooth, color: Colors.blue[600]),
            title: const Text('Mark Attendance'),
            subtitle: const Text('Select a class to mark attendance'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MyClassesScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.person, color: Colors.grey[700]),
            title: const Text('Profile'),
            subtitle: const Text('View and edit your profile'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StudentProfileScreen()),
              ).then((_) => _loadData());
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.settings, color: Colors.grey[700]),
            title: const Text('Settings'),
            subtitle: const Text('App settings'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.help_outline, color: Colors.blue),
            title: const Text('Help & Support'),
            onTap: () {
              Navigator.pop(context);
              showDialog(
                context: context,
                builder:
                    (context) => AlertDialog(
                      title: const Text('Help & Support'),
                      content: const SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'How to use:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 8),
                            Text('1. Browse and enroll in classes'),
                            Text('2. Use enrollment code to join'),
                            Text('3. Start broadcasting for attendance'),
                            Text('4. View your enrolled classes'),
                            SizedBox(height: 16),
                            Text(
                              'Need help?',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 8),
                            Text('Contact support at:'),
                            Text('support@presenceplus.com'),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline, color: Colors.blue),
            title: const Text('About'),
            onTap: () {
              Navigator.pop(context);
              showDialog(
                context: context,
                builder:
                    (context) => AlertDialog(
                      title: const Text('About Presence+'),
                      content: const Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Presence+',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text('Version 2.0.1'),
                          SizedBox(height: 16),
                          Text(
                            'Smart Bluetooth Attendance Tracker for Universities',
                          ),
                          SizedBox(height: 16),
                          Text('© 2026 Presence+. All rights reserved.'),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: () {
              Navigator.pop(context);
              _logout();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Dashboard'),
        backgroundColor: isDark ? Theme.of(context).appBarTheme.backgroundColor : Colors.blue[600],
        foregroundColor: Colors.white,
      ),
      drawer: _buildDrawer(context, user),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Welcome Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blue[600]!, Colors.blue[400]!],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Welcome back!',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _profile?.name ?? user?.email ?? 'Student',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_profile != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Roll No: ${_profile!.rollNumber}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Stats Card
                if (!_isLoading)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.blue.withValues(alpha: 0.1) : Colors.blue[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? Colors.blue.withValues(alpha: 0.3) : Colors.blue[200]!),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.blue.withValues(alpha: 0.2) : Colors.blue[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.class_,
                            color: isDark ? Colors.blue[300] : Colors.blue[700],
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _classCount.toString(),
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.blue[300] : Colors.blue[700],
                                ),
                              ),
                              Text(
                                _classCount == 1
                                    ? 'Enrolled Class'
                                    : 'Enrolled Classes',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 24),

                // Quick Actions
                const Text(
                  'Quick Actions',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                _buildActionCard(
                  context: context,
                  isDark: isDark,
                  icon: Icons.search,
                  title: 'Browse Classes',
                  subtitle: 'Find and enroll in classes',
                  color: Colors.green,
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BrowseClassesScreen(),
                      ),
                    );
                    _loadData();
                  },
                ),

                const SizedBox(height: 12),

                _buildActionCard(
                  context: context,
                  isDark: isDark,
                  icon: Icons.class_,
                  title: 'My Classes',
                  subtitle: 'View your enrolled classes',
                  color: Colors.blue,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyClassesScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                _buildActionCard(
                  context: context,
                  isDark: isDark,
                  icon: Icons.bluetooth,
                  title: 'Mark Attendance',
                  subtitle: 'Select a class to mark attendance',
                  color: Colors.blue,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyClassesScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // Info Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.amber.withValues(alpha: 0.1) : Colors.amber[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isDark ? Colors.amber.withValues(alpha: 0.3) : Colors.amber[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: isDark ? Colors.amber[300] : Colors.amber[700]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Browse classes to enroll, then start broadcasting when attendance is being taken',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.amber[200] : Colors.amber[900],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required BuildContext context,
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 16, color: isDark ? Colors.grey[600] : Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}
