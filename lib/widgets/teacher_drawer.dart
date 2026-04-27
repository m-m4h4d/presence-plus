import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';
import '../screens/mobile/role_selection_screen.dart';
import '../screens/mobile/teacher/teacher_screen.dart';
import '../screens/mobile/teacher/manage_classes_screen.dart';
import '../screens/mobile/teacher/attendance_records_screen.dart';
import '../screens/mobile/teacher/teacher_profile_screen.dart';
import '../screens/settings_screen.dart';
class TeacherDrawer extends StatefulWidget {
  const TeacherDrawer({super.key});

  @override
  State<TeacherDrawer> createState() => _TeacherDrawerState();
}

class _TeacherDrawerState extends State<TeacherDrawer> {
  bool _isUploadingImage = false;

  Future<void> _pickAndUpload() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final XFile? image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );
      if (image == null) return;

      setState(() => _isUploadingImage = true);

      final bytes = await File(image.path).readAsBytes();
      final base64Str = base64Encode(bytes);

      if (base64Str.length > 900000) {
        throw Exception('Image too large. Please pick a smaller one.');
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({'profileImageBase64': base64Str}, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile picture updated!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _logout(BuildContext context) async {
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
      await AuthService().signOut();
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          StreamBuilder<DocumentSnapshot>(
            stream: user != null
                ? FirebaseFirestore.instance
                    .collection('users')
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
                    final Uint8List bytes = base64Decode(base64Str);
                    avatarImage = MemoryImage(bytes);
                  } catch (_) {}
                }
              }

              return UserAccountsDrawerHeader(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.indigo[600]!, Colors.indigo[400]!],
                  ),
                ),
                currentAccountPicture: GestureDetector(
                  onTap: _isUploadingImage ? null : _pickAndUpload,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white,
                        backgroundImage: avatarImage,
                        child: avatarImage == null
                            ? Text(
                                (user?.displayName?.isNotEmpty == true
                                        ? user!.displayName![0]
                                        : user?.email?[0] ?? 'T')
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.indigo[600],
                                ),
                              )
                            : null,
                      ),
                      // Upload spinner overlay
                      if (_isUploadingImage)
                        Positioned.fill(
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            ),
                          ),
                        ),
                      // Camera badge
                      if (!_isUploadingImage)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.camera_alt,
                              size: 14,
                              color: Colors.indigo[600],
                            ),
                          ),
                        ),
                    ],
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
              );
            },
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
                MaterialPageRoute(
                    builder: (_) => const AttendanceRecordsScreen()),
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
                MaterialPageRoute(
                    builder: (_) => const TeacherProfileScreen()),
              );
            },
          ),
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
                builder: (context) => AlertDialog(
                  title: const Text('Help & Support'),
                  content: const SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('How to use:',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        SizedBox(height: 8),
                        Text('1. Create classes from "Manage Classes"'),
                        Text('2. Add students to your classes'),
                        Text('3. Take attendance using Bluetooth'),
                        Text('4. Export attendance to CSV'),
                        SizedBox(height: 16),
                        Text('Need help?',
                            style: TextStyle(fontWeight: FontWeight.bold)),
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
                      Text('Presence+',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text('Version 1.0.0'),
                      SizedBox(height: 16),
                      Text(
                          'Smart Bluetooth Attendance Tracker for Universities'),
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
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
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
