import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../screens/mobile/role_selection_screen.dart';
import '../screens/mobile/teacher/teacher_screen.dart';
import '../screens/mobile/teacher/manage_classes_screen.dart';
import '../screens/mobile/teacher/attendance_records_screen.dart';
import '../screens/mobile/teacher/teacher_profile_screen.dart';

class TeacherDrawer extends StatelessWidget {
  const TeacherDrawer({super.key});

  Future<void> _logout(BuildContext context) async {
    // Capture navigator reference BEFORE any async operations
    final navigator = Navigator.of(context, rootNavigator: true);
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
        print('Logging out...');
        
        // Sign out from Firebase
        await AuthService().signOut();
        print('Sign out successful');
        
        // Navigate using the captured navigator reference
        print('Navigating to role selection screen...');
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
          (route) => false,
        );
        print('Navigation complete');
      } catch (e) {
        print('Error during logout: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.indigo[600]!, Colors.indigo[400]!],
              ),
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                (user?.displayName?.isNotEmpty == true 
                    ? user!.displayName![0] 
                    : user?.email?[0] ?? 'T').toUpperCase(),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo[600],
                ),
              ),
            ),
            accountName: Text(
              user?.displayName ?? 'Teacher',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            accountEmail: Text(
              user?.email ?? '',
              style: const TextStyle(fontSize: 14),
            ),
          ),
          ListTile(
            leading: Icon(Icons.dashboard, color: Colors.indigo[600]),
            title: const Text('Dashboard'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const TeacherScreen()),
                (route) => false,
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.class_, color: Colors.indigo[600]),
            title: const Text('Manage Classes'),
            subtitle: const Text('Create and manage your classes'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ManageClassesScreen()),
              );
            },
          ),
          ListTile(
            leading: Icon(Icons.history, color: Colors.purple[600]),
            title: const Text('Attendance Records'),
            subtitle: const Text('View attendance history'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AttendanceRecordsScreen()),
              );
            },
          ),
          ListTile(
            leading: Icon(Icons.bluetooth_searching, color: Colors.green[600]),
            title: const Text('Take Attendance'),
            subtitle: const Text('Scan for students'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ManageClassesScreen()),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Select a class to take attendance'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.person, color: Colors.grey[700]),
            title: const Text('Profile'),
            subtitle: const Text('View your profile'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TeacherProfileScreen()),
              );
            },
          ),
          ListTile(
            leading: Icon(Icons.settings, color: Colors.grey[700]),
            title: const Text('Settings'),
            subtitle: const Text('App settings'),
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings screen coming soon'),
                  duration: Duration(seconds: 2),
                ),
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
                builder: (context) => AlertDialog(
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
                        Text('1. Create classes from "Manage Classes"'),
                        Text('2. Add students to your classes'),
                        Text('3. Take attendance using Bluetooth'),
                        Text('4. Export attendance to CSV'),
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
                builder: (context) => AlertDialog(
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
                      Text('Version 1.0.0'),
                      SizedBox(height: 16),
                      Text(
                        'Smart Bluetooth Attendance Tracker for Universities',
                      ),
                      SizedBox(height: 16),
                      Text('© 2024 Presence+. All rights reserved.'),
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
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
            onTap: () {
              Navigator.pop(context);
              _logout(context);
            },
          ),
        ],
      ),
    );
  }
}
