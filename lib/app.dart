import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'screens/mobile/role_selection_screen.dart';
import 'screens/web/admin_dashboard.dart';

class AttendanceApp extends StatelessWidget {
  const AttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Presence+',
      theme: ThemeData(
        useMaterial3: true,
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.grey[50],
      ),
      home: kIsWeb ? const AdminDashboard() : const RoleSelectionScreen(),
    );
  }
}