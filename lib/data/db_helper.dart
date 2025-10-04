// database_helper.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), 'sleep_tracker.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // สร้างตารางเป้าหมายการนอน
    await db.execute('''
      CREATE TABLE sleep_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        target_bedtime TEXT,
        target_wakeup_time TEXT,
        target_duration INTEGER,
        is_active BOOLEAN DEFAULT 1,
        created_at TEXT DEFAULT (datetime('now'))
      )
    ''');

    // สร้างตารางการนอน
    await db.execute('''
      CREATE TABLE sleep_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sleep_goal_id INTEGER,
        start_time TEXT,
        end_time TEXT,
        duration INTEGER,
        sleep_quality INTEGER,
        date TEXT,
        total_deep_sleep INTEGER,
        total_light_sleep INTEGER,
        sleep_efficiency REAL,
        sleep_score INTEGER,
        created_at TEXT DEFAULT (datetime('now')),
        FOREIGN KEY (sleep_goal_id) REFERENCES sleep_goals(id)
      )
    ''');

    // สร้างตารางข้อมูลเซนเซอร์ดิบ
    await db.execute('''
      CREATE TABLE sleep_sensor_data (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sleep_session_id INTEGER,
        start_time TEXT,
        end_time TEXT,
        duration INTEGER,
        sleep_stage TEXT,
        sleep_segment_type TEXT,
        stage_confidence REAL,
        heart_rate INTEGER,
        movement_level REAL,
        light_level REAL,
        data_source TEXT,
        source_id TEXT,
        is_interpolated BOOLEAN DEFAULT 0,
        created_at TEXT DEFAULT (datetime('now')),
        FOREIGN KEY (sleep_session_id) REFERENCES sleep_sessions(id)
      )
    ''');

    // สร้างตารางการวิเคราะห์
    await db.execute('''
      CREATE TABLE sleep_analytics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sleep_session_id INTEGER,
        analysis_type TEXT,
        time_period TEXT,
        deep_sleep_minutes INTEGER,
        light_sleep_minutes INTEGER,
        rem_sleep_minutes INTEGER,
        awake_minutes INTEGER,
        avg_heart_rate REAL,
        movement_count INTEGER,
        created_at TEXT DEFAULT (datetime('now')),
        FOREIGN KEY (sleep_session_id) REFERENCES sleep_sessions(id)
      )
    ''');

    // สร้างตารางความรู้สึก
    await db.execute('''
      CREATE TABLE morning_moods (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sleep_session_id INTEGER,
        mood_score INTEGER,
        notes TEXT,
        recorded_at TEXT DEFAULT (datetime('now')),
        FOREIGN KEY (sleep_session_id) REFERENCES sleep_sessions(id)
      )
    ''');

    // สร้างตารางการตั้งปลุก
    await db.execute('''
      CREATE TABLE alarms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sleep_goal_id INTEGER,
        alarm_time TEXT,
        is_active BOOLEAN DEFAULT 1,
        repeat_days TEXT,
        created_at TEXT DEFAULT (datetime('now')),
        FOREIGN KEY (sleep_goal_id) REFERENCES sleep_goals(id)
      )
    ''');
  }

  // 📝 เมธอดสำหรับจัดการ Sleep Goals
  Future<int> insertSleepGoal(Map<String, dynamic> goal) async {
    final db = await database;
    return await db.insert('sleep_goals', goal);
  }

  Future<List<Map<String, dynamic>>> getSleepGoals() async {
    final db = await database;
    return await db.query('sleep_goals', orderBy: 'created_at DESC');
  }

  Future<int> updateSleepGoal(int id, Map<String, dynamic> goal) async {
    final db = await database;
    return await db.update('sleep_goals', goal, where: 'id = ?', whereArgs: [id]);
  }

  // 🛌 เมธอดสำหรับจัดการ Sleep Sessions
  Future<int> insertSleepSession(Map<String, dynamic> session) async {
    final db = await database;
    return await db.insert('sleep_sessions', session);
  }

  Future<List<Map<String, dynamic>>> getSleepSessions() async {
    final db = await database;
    return await db.query('sleep_sessions', orderBy: 'start_time DESC');
  }

  Future<List<Map<String, dynamic>>> getSleepSessionsByDate(String date) async {
    final db = await database;
    return await db.query(
      'sleep_sessions',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'start_time DESC'
    );
  }

  // 📊 เมธอดสำหรับบันทึกข้อมูลจาก Google Sleep API
  Future<void> saveGoogleSleepData(Map<String, dynamic> googleData) async {
    final db = await database;
    
    // เริ่ม transaction เพื่อความปลอดภัยของข้อมูล
    await db.transaction((txn) async {
      // 1. บันทึก sleep session หลัก
      final sessionId = await txn.insert('sleep_sessions', {
        'start_time': googleData['startTime'],
        'end_time': googleData['endTime'],
        'duration': googleData['duration'] ~/ 60000, // แปลงเป็นนาที
        'date': _extractDate(googleData['startTime']),
        'sleep_segment_type': googleData['sleepSegmentType'],
        'created_at': DateTime.now().toIso8601String(),
      });

      // 2. บันทึก sleep stages
      if (googleData['stages'] != null) {
        for (final stage in googleData['stages']) {
          await txn.insert('sleep_sensor_data', {
            'sleep_session_id': sessionId,
            'start_time': stage['startTime'],
            'end_time': stage['endTime'],
            'duration': stage['duration'] ~/ 60000,
            'sleep_stage': stage['stage'],
            'sleep_segment_type': stage['sleepSegmentType'],
            'stage_confidence': stage['confidence'] ?? 0.8,
            'data_source': 'google_sleep_api',
            'source_id': stage['id'],
            'created_at': DateTime.now().toIso8601String(),
          });
        }
      }

      // 3. คำนวณและอัพเดทข้อมูลสรุป
      await _updateSessionSummary(txn, sessionId);
    });
  }

  String _extractDate(String isoString) {
    return isoString.split('T')[0];
  }

  Future<void> _updateSessionSummary(Transaction txn, int sessionId) async {
    // คำนวณเวลารวมของแต่ละ sleep stage
    final stageData = await txn.rawQuery('''
      SELECT 
        sleep_stage,
        SUM(duration) as total_duration
      FROM sleep_sensor_data 
      WHERE sleep_session_id = ?
      GROUP BY sleep_stage
    ''', [sessionId]);

    var totalDeep = 0, totalLight = 0, totalAwake = 0;
    
    for (final row in stageData) {
      final stage = row['sleep_stage'] as String;
      final duration = row['total_duration'] as int? ?? 0;
      
      if (stage == 'DEEP') totalDeep = duration;
      if (stage == 'LIGHT') totalLight = duration;
      if (stage == 'AWAKE') totalAwake = duration;
    }

    // คำนวณ sleep efficiency และ score
    final session = await txn.query(
      'sleep_sessions',
      where: 'id = ?',
      whereArgs: [sessionId]
    );

    if (session.isNotEmpty) {
      final totalTime = session.first['duration'] as int? ?? 1;
      final totalSleep = totalDeep + totalLight;
      final efficiency = (totalSleep / totalTime * 100).clamp(0, 100);
      
      // คำนวณ sleep score อย่างง่าย
      final score = _calculateSleepScore(totalDeep, totalLight, totalAwake, totalTime);

      await txn.update('sleep_sessions', {
        'total_deep_sleep': totalDeep,
        'total_light_sleep': totalLight,
        'sleep_efficiency': efficiency,
        'sleep_score': score,
        'sleep_quality': _scoreToQuality(score),
      }, where: 'id = ?', whereArgs: [sessionId]);
    }
  }

  int _calculateSleepScore(int deep, int light, int awake, int total) {
    final deepPercentage = (deep / total * 100);
    final awakePercentage = (awake / total * 100);
    
    var score = 70;
    
    if (deepPercentage >= 15 && deepPercentage <= 30) score += 15;
    else if (deepPercentage > 10) score += 5;
    
    if (awakePercentage > 15) score -= 20;
    else if (awakePercentage > 10) score -= 10;
    
    return score.clamp(0, 100);
  }

  int _scoreToQuality(int score) {
    if (score >= 85) return 5;
    if (score >= 70) return 4;
    if (score >= 60) return 3;
    if (score >= 50) return 2;
    return 1;
  }

  // 📈 เมธอดสำหรับจัดการ Sleep Analytics
  Future<int> insertSleepAnalytics(Map<String, dynamic> analytics) async {
    final db = await database;
    return await db.insert('sleep_analytics', analytics);
  }

  Future<List<Map<String, dynamic>>> getSleepAnalytics(int sessionId) async {
    final db = await database;
    return await db.query(
      'sleep_analytics',
      where: 'sleep_session_id = ?',
      whereArgs: [sessionId]
    );
  }

  // 😊 เมธอดสำหรับจัดการ Morning Moods
  Future<int> insertMorningMood(Map<String, dynamic> mood) async {
    final db = await database;
    return await db.insert('morning_moods', mood);
  }

  Future<Map<String, dynamic>?> getMorningMood(int sessionId) async {
    final db = await database;
    final results = await db.query(
      'morning_moods',
      where: 'sleep_session_id = ?',
      whereArgs: [sessionId],
      limit: 1
    );
    return results.isNotEmpty ? results.first : null;
  }

  // ⏰ เมธอดสำหรับจัดการ Alarms
  Future<int> insertAlarm(Map<String, dynamic> alarm) async {
    final db = await database;
    return await db.insert('alarms', alarm);
  }

  Future<List<Map<String, dynamic>>> getAlarms() async {
    final db = await database;
    return await db.query('alarms', where: 'is_active = 1');
  }

  Future<int> updateAlarm(int id, Map<String, dynamic> alarm) async {
    final db = await database;
    return await db.update('alarms', alarm, where: 'id = ?', whereArgs: [id]);
  }

  // 🗑️ เมธอดลบข้อมูล
  Future<int> deleteSleepSession(int id) async {
    final db = await database;
    return await db.delete('sleep_sessions', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteSleepGoal(int id) async {
    final db = await database;
    return await db.delete('sleep_goals', where: 'id = ?', whereArgs: [id]);
  }

  // 📊 เมธอดสำหรับดึงสถิติ
  Future<Map<String, dynamic>> getSleepStatistics(String startDate, String endDate) async {
    final db = await database;
    
    final stats = await db.rawQuery('''
      SELECT 
        AVG(sleep_score) as avg_score,
        AVG(sleep_efficiency) as avg_efficiency,
        AVG(total_deep_sleep) as avg_deep_sleep,
        AVG(total_light_sleep) as avg_light_sleep,
        COUNT(*) as total_sessions
      FROM sleep_sessions 
      WHERE date BETWEEN ? AND ?
    ''', [startDate, endDate]);

    return stats.isNotEmpty ? stats.first : {};
  }

  // ปิดการเชื่อมต่อ
  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}