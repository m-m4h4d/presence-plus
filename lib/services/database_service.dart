import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:csv/csv.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../models/attendance_session.dart';
import '../models/attendance_record.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'attendance.db');
    
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // Create attendance_sessions table
    await db.execute('''
      CREATE TABLE attendance_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        total_devices INTEGER NOT NULL,
        present_count INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    // Create attendance_records table
    await db.execute('''
      CREATE TABLE attendance_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id INTEGER NOT NULL,
        device_id TEXT NOT NULL,
        device_name TEXT NOT NULL,
        is_present INTEGER NOT NULL,
        signal_strength INTEGER,
        timestamp TEXT NOT NULL,
        FOREIGN KEY (session_id) REFERENCES attendance_sessions (id)
      )
    ''');
  }

  // Save attendance session and records
  Future<int> saveAttendanceSession({
    required Map<String, dynamic> students,
    required Map<String, dynamic> scanResults,
    String? notes,
  }) async {
    final db = await database;
    
    // Count present students
    int presentCount = 0;
    List<AttendanceRecord> records = [];
    DateTime now = DateTime.now();
    
    // Prepare records
    for (var entry in students.entries) {
      final deviceId = entry.key;
      final student = entry.value;
      final isPresent = student.present as bool;
      
      if (isPresent) presentCount++;
      
      // Get device name and signal strength
      String deviceName = 'Unknown Device';
      int? signalStrength;
      
      if (scanResults.containsKey(deviceId)) {
        final result = scanResults[deviceId];
        if (result.device.platformName.isNotEmpty) {
          deviceName = result.device.platformName;
        } else if (result.advertisementData.localName.isNotEmpty) {
          deviceName = result.advertisementData.localName;
        }
        signalStrength = result.rssi;
      }
      
      records.add(AttendanceRecord(
        sessionId: 0, // Will be updated after session is saved
        deviceId: deviceId,
        deviceName: deviceName,
        isPresent: isPresent,
        signalStrength: signalStrength,
        timestamp: now,
      ));
    }
    
    // Create session
    final session = AttendanceSession(
      date: now,
      totalDevices: students.length,
      presentCount: presentCount,
      notes: notes,
    );
    
    // Save session and get ID
    final sessionId = await db.insert('attendance_sessions', session.toMap());
    
    // Save records with session ID
    for (var record in records) {
      final recordWithSessionId = AttendanceRecord(
        sessionId: sessionId,
        deviceId: record.deviceId,
        deviceName: record.deviceName,
        isPresent: record.isPresent,
        signalStrength: record.signalStrength,
        timestamp: record.timestamp,
      );
      
      await db.insert('attendance_records', recordWithSessionId.toMap());
    }
    
    return sessionId;
  }

  // Get all attendance sessions
  Future<List<AttendanceSession>> getAllSessions() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'attendance_sessions',
      orderBy: 'date DESC',
    );
    
    return List.generate(maps.length, (i) {
      return AttendanceSession.fromMap(maps[i]);
    });
  }

  // Get records for a specific session
  Future<List<AttendanceRecord>> getSessionRecords(int sessionId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'attendance_records',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'device_name ASC',
    );
    
    return List.generate(maps.length, (i) {
      return AttendanceRecord.fromMap(maps[i]);
    });
  }

  // Export attendance data to CSV
  Future<void> exportToCSV({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await database;
    
    // Build query with date filters
    String whereClause = '';
    List<dynamic> whereArgs = [];
    
    if (startDate != null && endDate != null) {
      whereClause = 'WHERE s.date BETWEEN ? AND ?';
      whereArgs = [startDate.toIso8601String(), endDate.toIso8601String()];
    } else if (startDate != null) {
      whereClause = 'WHERE s.date >= ?';
      whereArgs = [startDate.toIso8601String()];
    } else if (endDate != null) {
      whereClause = 'WHERE s.date <= ?';
      whereArgs = [endDate.toIso8601String()];
    }
    
    // Query with JOIN to get session and record data
    final query = '''
      SELECT 
        s.date as session_date,
        s.total_devices,
        s.present_count,
        s.notes,
        r.device_id,
        r.device_name,
        r.is_present,
        r.signal_strength,
        r.timestamp
      FROM attendance_sessions s
      LEFT JOIN attendance_records r ON s.id = r.session_id
      $whereClause
      ORDER BY s.date DESC, r.device_name ASC
    ''';
    
    final List<Map<String, dynamic>> results = await db.rawQuery(query, whereArgs);
    
    if (results.isEmpty) {
      throw Exception('No attendance data found for the selected period');
    }
    
    // Prepare CSV data
    List<List<dynamic>> csvData = [
      [
        'Session Date',
        'Session Time',
        'Total Devices',
        'Present Count',
        'Device Name',
        'Device ID',
        'Status',
        'Signal Strength (dBm)',
        'Notes'
      ]
    ];
    
    for (var row in results) {
      if (row['device_id'] != null) {
        final sessionDate = DateTime.parse(row['session_date']);
        csvData.add([
          DateFormat('yyyy-MM-dd').format(sessionDate),
          DateFormat('HH:mm:ss').format(sessionDate),
          row['total_devices'],
          row['present_count'],
          row['device_name'],
          row['device_id'],
          row['is_present'] == 1 ? 'Present' : 'Absent',
          row['signal_strength'] ?? 'N/A',
          row['notes'] ?? '',
        ]);
      }
    }
    
    // Convert to CSV string
    String csvString = const ListToCsvConverter().convert(csvData);
    
    // Create filename with timestamp
    String timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    String filename = 'attendance_export_$timestamp.csv';
    
    // Create temporary file
    final directory = Directory.systemTemp;
    final file = File('${directory.path}/$filename');
    await file.writeAsString(csvString);
    
    // Share the file
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Attendance Export - ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
      subject: 'Presence+ Attendance Export',
    );
  }

  // Get attendance statistics
  Future<Map<String, dynamic>> getAttendanceStats() async {
    final db = await database;
    
    // Total sessions
    final totalSessionsResult = await db.rawQuery('SELECT COUNT(*) as count FROM attendance_sessions');
    final totalSessions = totalSessionsResult.first['count'] as int;
    
    // Total records
    final totalRecordsResult = await db.rawQuery('SELECT COUNT(*) as count FROM attendance_records');
    final totalRecords = totalRecordsResult.first['count'] as int;
    
    // Average attendance
    final avgAttendanceResult = await db.rawQuery('''
      SELECT AVG(present_count * 1.0 / total_devices) as avg_rate 
      FROM attendance_sessions 
      WHERE total_devices > 0
    ''');
    final avgAttendance = (avgAttendanceResult.first['avg_rate'] as double?) ?? 0.0;
    
    // Recent sessions (last 7 days)
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    final recentSessionsResult = await db.rawQuery('''
      SELECT COUNT(*) as count 
      FROM attendance_sessions 
      WHERE date >= ?
    ''', [sevenDaysAgo.toIso8601String()]);
    final recentSessions = recentSessionsResult.first['count'] as int;
    
    return {
      'totalSessions': totalSessions,
      'totalRecords': totalRecords,
      'averageAttendanceRate': (avgAttendance * 100).round(),
      'recentSessions': recentSessions,
    };
  }

  // Delete old records (cleanup)
  Future<void> deleteOldRecords({int daysToKeep = 90}) async {
    final db = await database;
    final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));
    
    // Delete old records first (due to foreign key constraint)
    await db.delete(
      'attendance_records',
      where: 'session_id IN (SELECT id FROM attendance_sessions WHERE date < ?)',
      whereArgs: [cutoffDate.toIso8601String()],
    );
    
    // Delete old sessions
    await db.delete(
      'attendance_sessions',
      where: 'date < ?',
      whereArgs: [cutoffDate.toIso8601String()],
    );
  }
}