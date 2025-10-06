// database_helper.dart
import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Database helper สำหรับแอพติดตามการนอน (Sleep Tracker)
/// - สร้างเฉพาะ schema ปัจจุบัน (ไม่มี migration จาก schema เก่า)
/// - คอมเมนต์เป็นภาษาไทยเพื่อให้อ่านเข้าใจง่าย
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;
  static const int _dbVersion =
      1; // เริ่มต้นเป็นเวอร์ชัน 1 สำหรับ schema ปัจจุบัน

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), 'sleep_tracker.db');
    return await openDatabase(path, version: _dbVersion, onCreate: _onCreate);
  }

  // ============================
  // onCreate: สร้างตารางทั้งหมด (schema ปัจจุบัน)
  // ============================
  Future<void> _onCreate(Database db, int version) async {
    await db.transaction((txn) async {
      // 1) sleep_goals (metadata / template)
      await txn.execute('''
        CREATE TABLE IF NOT EXISTS sleep_goals (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT DEFAULT 'Default Goal',
          default_target_duration INTEGER,
          is_active BOOLEAN DEFAULT 1,
          created_at TEXT DEFAULT (datetime('now'))
        )
      ''');

      // 2) sleep_goal_schedules (one row per weekday per goal)
      await txn.execute('''
        CREATE TABLE IF NOT EXISTS sleep_goal_schedules (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sleep_goal_id INTEGER NOT NULL,
          weekday INTEGER NOT NULL,
          bedtime TEXT,
          bedtime_minutes INTEGER,
          wakeup_time TEXT,
          wakeup_minutes INTEGER,
          target_duration_min INTEGER,
          target_duration_max INTEGER,
          is_active BOOLEAN DEFAULT 1,
          alarm_enabled BOOLEAN DEFAULT 1,
          alarm_time TEXT,
          alarm_minutes INTEGER,
          alarm_sound TEXT,
          snooze_enabled BOOLEAN DEFAULT 0,
          snooze_minutes INTEGER DEFAULT 10,
          created_at TEXT DEFAULT (datetime('now')),
          FOREIGN KEY (sleep_goal_id) REFERENCES sleep_goals(id)
        )
      ''');

      // 3) sleep_sessions
      await txn.execute('''
        CREATE TABLE IF NOT EXISTS sleep_sessions (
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

      // 4) sleep_sensor_data
      await txn.execute('''
        CREATE TABLE IF NOT EXISTS sleep_sensor_data (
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

      // 5) sleep_analytics
      await txn.execute('''
        CREATE TABLE IF NOT EXISTS sleep_analytics (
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

      // 6) morning_moods
      await txn.execute('''
        CREATE TABLE IF NOT EXISTS morning_moods (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sleep_session_id INTEGER,
          mood_score INTEGER,
          notes TEXT,
          recorded_at TEXT DEFAULT (datetime('now')),
          FOREIGN KEY (sleep_session_id) REFERENCES sleep_sessions(id)
        )
      ''');

      // 7) sleep_goal_results
      await txn.execute('''
        CREATE TABLE IF NOT EXISTS sleep_goal_results (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sleep_goal_id INTEGER,
          sleep_goal_schedule_id INTEGER,
          sleep_session_id INTEGER,
          met BOOLEAN,
          details TEXT,
          evaluated_at TEXT DEFAULT (datetime('now')),
          FOREIGN KEY (sleep_goal_id) REFERENCES sleep_goals(id),
          FOREIGN KEY (sleep_goal_schedule_id) REFERENCES sleep_goal_schedules(id),
          FOREIGN KEY (sleep_session_id) REFERENCES sleep_sessions(id)
        )
      ''');
    });
  }

  // ============================
  // Public DB methods (CRUD) — Sleep Goals
  // ============================
  Future<int> insertSleepGoal(Map<String, dynamic> goal) async {
    final db = await database;
    return await db.insert('sleep_goals', {
      'name': goal['name'] ?? 'Goal',
      'default_target_duration': goal['default_target_duration'],
      'is_active': goal['is_active'] ?? 1,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getSleepGoals() async {
    final db = await database;
    return await db.query('sleep_goals', orderBy: 'created_at DESC');
  }

  Future<int> updateSleepGoal(int id, Map<String, dynamic> goal) async {
    final db = await database;
    return await db.update(
      'sleep_goals',
      goal,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteSleepGoal(int id) async {
    final db = await database;
    // ลบ schedule ที่เกี่ยวข้องก่อน แล้วค่อยลบ goal
    await db.delete(
      'sleep_goal_schedules',
      where: 'sleep_goal_id = ?',
      whereArgs: [id],
    );
    return await db.delete('sleep_goals', where: 'id = ?', whereArgs: [id]);
  }

  // ============================
  // Schedules (per-weekday)
  // ============================
  Future<int> insertSchedule(Map<String, dynamic> schedule) async {
    final db = await database;
    return await db.insert('sleep_goal_schedules', schedule);
  }

  Future<List<Map<String, dynamic>>> getSchedulesByWeekday(int weekday) async {
    final db = await database;
    return await db.query(
      'sleep_goal_schedules',
      where: 'weekday = ? AND is_active = 1',
      whereArgs: [weekday],
      orderBy: 'sleep_goal_id',
    );
  }

  Future<List<Map<String, dynamic>>> getSchedulesForGoal(int goalId) async {
    final db = await database;
    return await db.query(
      'sleep_goal_schedules',
      where: 'sleep_goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'weekday',
    );
  }

  Future<int> updateSchedule(int id, Map<String, dynamic> schedule) async {
    final db = await database;
    return await db.update(
      'sleep_goal_schedules',
      schedule,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteSchedule(int id) async {
    final db = await database;
    return await db.delete(
      'sleep_goal_schedules',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ============================
  // Sleep Sessions + Google Sleep API integration
  // ============================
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
      orderBy: 'start_time DESC',
    );
  }

  /// บันทึกข้อมูลจาก Google Sleep API (รับรูปแบบเป็น Map)
  /// - โค้ดจะทำงานใน transaction: insert session -> insert stages -> update summary
  Future<void> saveGoogleSleepData(Map<String, dynamic> googleData) async {
    final db = await database;

    await db.transaction((txn) async {
      // แปลงค่า start/end และ duration (สมมติ googleData ให้เป็น ISO timestamps และ duration เป็น ms)
      final String startIso = googleData['startTime'] as String;
      final String endIso = googleData['endTime'] as String;
      final int durationMs = googleData['duration'] as int? ?? 0;
      final int durationMinutes = (durationMs / 60000).round();

      // 1) insert sleep_sessions
      final sessionId = await txn.insert('sleep_sessions', {
        'start_time': startIso,
        'end_time': endIso,
        'duration': durationMinutes,
        'date': _extractDateFromIso(startIso),
        'created_at': DateTime.now().toIso8601String(),
      });

      // 2) insert stages -> sleep_sensor_data
      final stages = googleData['stages'] as List<dynamic>? ?? [];
      for (final stage in stages) {
        final String stageStart = stage['startTime'] as String? ?? '';
        final String stageEnd = stage['endTime'] as String? ?? '';
        final int stageDurationMs = stage['duration'] as int? ?? 0;
        final int stageMinutes = (stageDurationMs / 60000).round();

        await txn.insert('sleep_sensor_data', {
          'sleep_session_id': sessionId,
          'start_time': stageStart,
          'end_time': stageEnd,
          'duration': stageMinutes,
          'sleep_stage': stage['stage'] ?? stage['sleepStage'] ?? 'UNKNOWN',
          'sleep_segment_type':
              stage['sleepSegmentType'] ?? stage['segment'] ?? null,
          'stage_confidence': (stage['confidence'] ?? 0.8),
          'heart_rate': stage['heartRate'] ?? null,
          'movement_level': stage['movement'] ?? null,
          'light_level': stage['light'] ?? null,
          'data_source': 'google_sleep_api',
          'source_id': stage['id'] ?? null,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      // 3) คำนวณสรุปและ update session
      await _updateSessionSummary(txn, sessionId);
    });
  }

  String _extractDateFromIso(String iso) {
    if (iso.contains('T')) return iso.split('T')[0];
    // ถ้าไม่มี T ให้ fallback
    return iso.split(' ').first;
  }

  Future<void> _updateSessionSummary(Transaction txn, int sessionId) async {
    // คำนวณเวลารวมของแต่ละ sleep stage (หน่วยเป็นนาที)
    final List<Map<String, Object?>> stageData = await txn.rawQuery(
      '''
      SELECT sleep_stage, SUM(duration) as total_duration
      FROM sleep_sensor_data
      WHERE sleep_session_id = ?
      GROUP BY sleep_stage
    ''',
      [sessionId],
    );

    int totalDeep = 0, totalLight = 0, totalAwake = 0;

    for (final row in stageData) {
      final stage = (row['sleep_stage'] ?? '') as String;
      final totalDuration = row['total_duration'];
      final duration = (totalDuration is int)
          ? totalDuration
          : int.tryParse(totalDuration.toString()) ?? 0;

      if (stage.toUpperCase() == 'DEEP')
        totalDeep = duration;
      else if (stage.toUpperCase() == 'LIGHT')
        totalLight = duration;
      else if (stage.toUpperCase() == 'AWAKE' ||
          stage.toUpperCase() == 'AWAKENINGS')
        totalAwake = duration;
    }

    // ดึง session เพื่อคำนวณ
    final List<Map<String, Object?>> sessions = await txn.query(
      'sleep_sessions',
      where: 'id = ?',
      whereArgs: [sessionId],
    );

    if (sessions.isEmpty) return;
    final session = sessions.first;
    final totalTime = (session['duration'] is int)
        ? session['duration'] as int
        : int.tryParse(session['duration'].toString()) ?? 1;
    final totalSleep = totalDeep + totalLight;
    double efficiency = 0.0;
    if (totalTime > 0) efficiency = (totalSleep / totalTime * 100);
    if (efficiency.isNaN) efficiency = 0.0;
    if (efficiency < 0) efficiency = 0.0;

    final int score = _calculateSleepScore(
      totalDeep,
      totalLight,
      totalAwake,
      totalTime,
    );

    await txn.update(
      'sleep_sessions',
      {
        'total_deep_sleep': totalDeep,
        'total_light_sleep': totalLight,
        'sleep_efficiency': efficiency,
        'sleep_score': score,
        'sleep_quality': _scoreToQuality(score),
      },
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  // การคำนวณเปอร์เซนการนอนหลับที่ดี
  int _calculateSleepScore(int deep, int light, int awake, int total) {
    if (total <= 0) return 0;

    // แปลงนาทีเป็นชั่วโมง
    final double totalHours = total / 60.0;
    final double deepPercentage = (deep / total * 100);
    final double awakePercentage = (awake / total * 100);
    final double sleepEfficiency = ((deep + light) / total * 100);

    // เริ่มต้นที่ 50 คะแนน
    double score = 50.0;

    // 1. คะแนนจากระยะเวลานอนรวม (น้ำหนัก 35%)
    if (totalHours >= 7.0 && totalHours <= 9.0) {
      score += 35; // นอนพอดี 7-9 ชม.
    } else if (totalHours >= 6.0 && totalHours < 7.0) {
      score += 25; // นอนน้อยไปหน่อย
    } else if (totalHours >= 9.0 && totalHours < 10.0) {
      score += 28; // นอนมากไปหน่อย
    } else if (totalHours >= 5.0 && totalHours < 6.0) {
      score += 15; // นอนน้อยมาก
    } else if (totalHours >= 10.0 && totalHours < 11.0) {
      score += 20; // นอนมากเกินไป
    } else if (totalHours < 5.0) {
      score += 5; // นอนน้อยวิกฤต
    } else {
      score += 10; // นอนมากเกิน 11 ชม.
    }

    // 2. คะแนนจากเปอร์เซ็นต์การนอนลึก (น้ำหนัก 25%)
    if (deepPercentage >= 15.0 && deepPercentage <= 25.0) {
      score += 25; // นอนลึกพอดี
    } else if (deepPercentage >= 10.0 && deepPercentage < 15.0) {
      score += 18; // นอนลึกน้อยไป
    } else if (deepPercentage >= 25.0 && deepPercentage < 30.0) {
      score += 20; // นอนลึกมากไป
    } else if (deepPercentage >= 5.0 && deepPercentage < 10.0) {
      score += 10; // นอนลึกน้อยมาก
    } else if (deepPercentage < 5.0) {
      score += 3; // แทบไม่มีการนอนลึก
    } else {
      score += 15; // นอนลึกมากเกิน 30%
    }

    // 3. คะแนนจากเปอร์เซ็นต์ตื่น/กระดุกตัว (น้ำหนัก 20%)
    if (awakePercentage < 5.0) {
      score += 20; // ตื่นน้อยมาก
    } else if (awakePercentage >= 5.0 && awakePercentage < 10.0) {
      score += 15; // ตื่นปกติ
    } else if (awakePercentage >= 10.0 && awakePercentage < 15.0) {
      score += 8; // ตื่นบ่อย
    } else if (awakePercentage >= 15.0 && awakePercentage < 25.0) {
      score += 3; // ตื่นบ่อยมาก
    } else {
      score += 0; // ตื่นมากเกินไป
    }

    // 4. คะแนนจากประสิทธิภาพการนอน (น้ำหนัก 20%)
    if (sleepEfficiency >= 85.0) {
      score += 20; // ประสิทธิภาพดีมาก
    } else if (sleepEfficiency >= 75.0) {
      score += 15; // ประสิทธิภาพดี
    } else if (sleepEfficiency >= 65.0) {
      score += 10; // ประสิทธิภาพพอใช้
    } else if (sleepEfficiency >= 50.0) {
      score += 5; // ประสิทธิภาพต่ำ
    } else {
      score += 0; // ประสิทธิภาพต่ำมาก
    }

    // ปัดให้อยู่ในช่วง 0-100
    int finalScore = score.round();
    if (finalScore < 0) finalScore = 0;
    if (finalScore > 100) finalScore = 100;

    return finalScore;
  }

  int _scoreToQuality(int score) {
    if (score >= 85) return 5;
    if (score >= 70) return 4;
    if (score >= 60) return 3;
    if (score >= 50) return 2;
    return 1;
  }

  // ============================
  // Sleep analytics
  // ============================
  Future<int> insertSleepAnalytics(Map<String, dynamic> analytics) async {
    final db = await database;
    return await db.insert('sleep_analytics', analytics);
  }

  Future<List<Map<String, dynamic>>> getSleepAnalytics(int sessionId) async {
    final db = await database;
    return await db.query(
      'sleep_analytics',
      where: 'sleep_session_id = ?',
      whereArgs: [sessionId],
    );
  }

  // ============================
  // Morning moods
  // ============================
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
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  // ============================
  // Sleep goal results (evaluation)
  // ============================
  Future<int> insertGoalResult(Map<String, dynamic> result) async {
    final db = await database;
    return await db.insert('sleep_goal_results', result);
  }

  Future<List<Map<String, dynamic>>> getGoalResultsForSession(
    int sessionId,
  ) async {
    final db = await database;
    return await db.query(
      'sleep_goal_results',
      where: 'sleep_session_id = ?',
      whereArgs: [sessionId],
    );
  }

  /// ดึงข้อมูล mood ตาม sleep_session_id (รายการ)
  Future<List<Map<String, dynamic>>> getMoodsBySessionId(int sessionId) async {
    final db = await database;
    return await db.query(
      'morning_moods',
      where: 'sleep_session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'recorded_at DESC',
    );
  }

  /// ดึง morning mood แบบ object เดียว (ตัวล่าสุด)
  Future<Map<String, dynamic>?> getMorningMoodBySessionId(int sessionId) async {
    final db = await database;
    final results = await db.query(
      'morning_moods',
      where: 'sleep_session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'recorded_at DESC',
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  /// อัปเดต morning mood
  Future<int> updateMorningMood(Map<String, dynamic> mood) async {
    final db = await database;
    final id = mood['id'];
    if (id == null) throw Exception('Cannot update mood without id');
    return await db.update(
      'morning_moods',
      mood,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// ดึง sleep session ตามวันที่
  Future<Map<String, dynamic>?> getSleepSessionByDate(DateTime date) async {
    final db = await database;
    final dateStr = date.toIso8601String().split('T')[0];
    final results = await db.query(
      'sleep_sessions',
      where: 'date = ?',
      whereArgs: [dateStr],
      orderBy: 'start_time DESC',
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  /// ดึง mood scores ทั้งหมดจัดกลุ่มตามวันที่
  Future<Map<DateTime, int>> getAllMoodScoresByDate() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT s.date, m.mood_score
      FROM morning_moods m
      INNER JOIN sleep_sessions s ON m.sleep_session_id = s.id
      ORDER BY s.date DESC
    ''');

    final Map<DateTime, int> moodMap = {};
    for (final row in result) {
      final dateStr = row['date'] as String;
      final score = row['mood_score'] as int;
      try {
        final date = DateTime.parse(dateStr);
        final normalizedDate = DateTime(date.year, date.month, date.day);
        moodMap[normalizedDate] = score;
      } catch (e) {
        print('Error parsing date: $dateStr - $e');
      }
    }
    return moodMap;
  }

  // ============================
  // Pet Profile Management
  // ============================

  /// ดึงสัตว์เลี้ยงที่เลือก (ตัวแรก)
  Future<Map<String, dynamic>?> getSelectedPet() async {
    final db = await database;
    // สร้างตารางถ้ายังไม่มี
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pet_profiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        species TEXT NOT NULL,
        gender TEXT NOT NULL,
        date_of_birth TEXT NOT NULL,
        happiness_level INTEGER NOT NULL DEFAULT 85,
        pet_asset TEXT NOT NULL,
        created_at TEXT DEFAULT (datetime('now'))
      )
    ''');

    final results = await db.query('pet_profiles', limit: 1);
    return results.isNotEmpty ? results.first : null;
  }

  /// เพิ่มสัตว์เลี้ยงใหม่
  Future<int> insertPet(Map<String, dynamic> pet) async {
    final db = await database;
    return await db.insert('pet_profiles', {
      'name': pet['name'],
      'species': pet['species'],
      'gender': pet['gender'],
      'date_of_birth': pet['date_of_birth'],
      'happiness_level': pet['happiness_level'] ?? 85,
      'pet_asset': pet['pet_asset'],
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// อัปเดตข้อมูลสัตว์เลี้ยง
  Future<int> updatePet(Map<String, dynamic> pet) async {
    final db = await database;
    final id = pet['id'];
    if (id == null) throw Exception('Cannot update pet without id');
    return await db.update(
      'pet_profiles',
      pet,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ============================
  // Data Cleanup (ลบข้อมูลเก่า)
  // ============================

  /// ลบข้อมูลที่เก่ากว่า X วัน (ค่าเริ่มต้น 90 วัน)
  Future<void> cleanupOldData({int daysToKeep = 90}) async {
    final db = await database;
    final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));
    final dateStr = cutoffDate.toIso8601String();

    try {
      // ลบ sleep_sessions เก่า
      final deletedSessions = await db.delete(
        'sleep_sessions',
        where: 'start_time < ?',
        whereArgs: [dateStr],
      );

      // ลบ sleep_sensor_data ที่ไม่มี session แล้ว
      final deletedSensorData = await db.rawDelete('''
        DELETE FROM sleep_sensor_data 
        WHERE sleep_session_id NOT IN (SELECT id FROM sleep_sessions)
      ''');

      // ลบ morning_moods ที่ไม่มี session แล้ว
      final deletedMoods = await db.rawDelete('''
        DELETE FROM morning_moods 
        WHERE sleep_session_id NOT IN (SELECT id FROM sleep_sessions)
      ''');

      // ลบ sleep_analytics ที่ไม่มี session แล้ว
      final deletedAnalytics = await db.rawDelete('''
        DELETE FROM sleep_analytics 
        WHERE sleep_session_id NOT IN (SELECT id FROM sleep_sessions)
      ''');

      print('🗑️ ลบข้อมูลเก่ากว่า $daysToKeep วัน:');
      print('  - Sessions: $deletedSessions');
      print('  - Sensor Data: $deletedSensorData');
      print('  - Moods: $deletedMoods');
      print('  - Analytics: $deletedAnalytics');
    } catch (e) {
      print('❌ Error cleanup data: $e');
    }
  }

  // ============================
  // Utilities: statistics
  // ============================
  Future<Map<String, dynamic>> getSleepStatistics(
    String startDate,
    String endDate,
  ) async {
    final db = await database;
    final stats = await db.rawQuery(
      '''
      SELECT 
        AVG(sleep_score) as avg_score,
        AVG(sleep_efficiency) as avg_efficiency,
        AVG(total_deep_sleep) as avg_deep_sleep,
        AVG(total_light_sleep) as avg_light_sleep,
        COUNT(*) as total_sessions
      FROM sleep_sessions 
      WHERE date BETWEEN ? AND ?
    ''',
      [startDate, endDate],
    );

    return stats.isNotEmpty ? stats.first : {};
  }

  // ============================
  // Cleanup / close
  // ============================
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
