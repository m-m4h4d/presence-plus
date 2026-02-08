import 'package:flutter/material.dart';
import 'screens/role_selection_screen.dart';


class AttendanceApp extends StatelessWidget {
const AttendanceApp({super.key});


@override
Widget build(BuildContext context) {
return MaterialApp(
title: 'Presence+',
theme: ThemeData(useMaterial3: true),
home: const RoleSelectionScreen(),
);
}
}