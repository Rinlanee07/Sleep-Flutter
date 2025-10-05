// test/sleep_data_test_helper.dart
import 'dart:math';
import 'package:flutter/material.dart';
import '../lib/data/db_helper.dart';

/// Helper สำหรับสร้างข้อมูลทดสอบการนอน
/// ใช้สำหรับทดสอบว่ากราฟแสดงผลถูกต้องหรือไม่
class SleepDataTestHelper {
  final DatabaseHelper _db = DatabaseHelper();

  /// สร้างข้อมูลการนอนจำลองสำหรับ 7 วันล่าสุด
  /// 
  /// จะสร้าง:
  /// - Sleep sessions (การนอนแต่ละคืน)
  /// - Sleep sensor data (ข้อมูลการนอนแบบละเอียด - จุดต่างๆ บนกราฟ)
  /// - Morning moods (คะแนนอารมณ์ตอนเช้า)
  Future<void> generateTestSleepData({int days = 7}) async {
    debugPrint('🧪 กำลังสร้างข้อมูลทดสอบ $days วัน...');

    try {
      final database = await _db.database;

      // ลบข้อมูลเก่าก่อน (ถ้ามี)
      await database.delete('sleep_sensor_data');
      await database.delete('morning_moods');
      await database.delete('sleep_sessions');

      // สร้างข้อมูลย้อนหลัง
      for (int i = days - 1; i >= 0; i--) {
        final date = DateTime.now().subtract(Duration(days: i));
        await _createSleepSessionForDate(date);
      }

      debugPrint('✅ สร้างข้อมูลทดสอบเสร็จสิ้น!');
    } catch (e) {
      debugPrint('❌ Error: $e');
    }
  }

  /// สร้างข้อมูลการนอนสำหรับวันที่กำหนด
  Future<void> _createSleepSessionForDate(DateTime date) async {
    final random = Random();

    // กำหนดเวลานอน (22:00 - 23:30)
    final bedtimeHour = 22 + random.nextInt(2);
    final bedtimeMinute = random.nextInt(60);
    final startTime = DateTime(
      date.year,
      date.month,
      date.day,
      bedtimeHour,
      bedtimeMinute,
    );

    // กำหนดระยะเวลาการนอน (6-9 ชั่วโมง)
    final sleepDurationMinutes = 360 + random.nextInt(180); // 6-9 ชม.
    final endTime = startTime.add(Duration(minutes: sleepDurationMinutes));

    debugPrint('  📅 สร้างข้อมูล: ${_formatDate(date)} เวลา ${startTime.hour}:${startTime.minute.toString().padLeft(2, '0')}');

    // 1. สร้าง sleep session
    final sessionId = await _db.insertSleepSession({
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'duration': sleepDurationMinutes,
      'date': _formatDate(date),
      'created_at': DateTime.now().toIso8601String(),
    });

    // 2. สร้างข้อมูล sensor data (จุดบนกราฟ)
    await _createSensorDataForSession(sessionId, startTime, endTime);

    // 3. สร้าง morning mood
    final moodScore = 3 + random.nextInt(3); // 3-5
    await _db.insertMorningMood({
      'sleep_session_id': sessionId,
      'mood_score': moodScore,
      'notes': 'Test data',
      'recorded_at': endTime.add(const Duration(minutes: 30)).toIso8601String(),
    });

    debugPrint('    ✓ Session ID: $sessionId, Duration: ${(sleepDurationMinutes / 60).toStringAsFixed(1)}h, Mood: $moodScore');
  }

  /// สร้างข้อมูล sensor data สำหรับการนอน 1 ครั้ง
  /// จะสร้างจุดข้อมูลทุก 5 นาที ตลอดช่วงเวลาที่นอน
  Future<void> _createSensorDataForSession(
    int sessionId,
    DateTime startTime,
    DateTime endTime,
  ) async {
    final database = await _db.database;
    final random = Random();
    final duration = endTime.difference(startTime);
    final intervals = (duration.inMinutes / 5).round(); // จุดข้อมูลทุก 5 นาที

    int deepSleepMinutes = 0;
    int lightSleepMinutes = 0;
    int remSleepMinutes = 0;
    int awakeMinutes = 0;

    // สร้างจุดข้อมูลตามช่วงเวลา
    for (int i = 0; i < intervals; i++) {
      final currentTime = startTime.add(Duration(minutes: i * 5));
      final progressPercent = i / intervals;

      // จำลองรูปแบบการนอน (นอนตื้น -> นอนลึก -> REM -> ตื่น)
      String sleepStage;
      double stageConfidence;
      double movementLevel;

      if (progressPercent < 0.15) {
        // 15% แรก: นอนตื้น (กำลังเริ่มหลับ)
        sleepStage = 'LIGHT';
        stageConfidence = 0.4 + random.nextDouble() * 0.2;
        movementLevel = 0.2 + random.nextDouble() * 0.3;
        lightSleepMinutes += 5;
      } else if (progressPercent < 0.4) {
        // 15-40%: นอนลึก
        sleepStage = 'DEEP';
        stageConfidence = 0.7 + random.nextDouble() * 0.2;
        movementLevel = 0.0 + random.nextDouble() * 0.1;
        deepSleepMinutes += 5;
      } else if (progressPercent < 0.7) {
        // 40-70%: สลับระหว่างนอนลึกและ REM
        if (random.nextBool()) {
          sleepStage = 'REM';
          stageConfidence = 0.8 + random.nextDouble() * 0.15;
          movementLevel = 0.1 + random.nextDouble() * 0.2;
          remSleepMinutes += 5;
        } else {
          sleepStage = 'DEEP';
          stageConfidence = 0.7 + random.nextDouble() * 0.2;
          movementLevel = 0.0 + random.nextDouble() * 0.1;
          deepSleepMinutes += 5;
        }
      } else if (progressPercent < 0.9) {
        // 70-90%: นอนตื้น
        sleepStage = 'LIGHT';
        stageConfidence = 0.5 + random.nextDouble() * 0.2;
        movementLevel = 0.2 + random.nextDouble() * 0.2;
        lightSleepMinutes += 5;
      } else {
        // 90-100%: เริ่มตื่น
        sleepStage = random.nextBool() ? 'LIGHT' : 'AWAKE';
        stageConfidence = 0.3 + random.nextDouble() * 0.3;
        movementLevel = 0.3 + random.nextDouble() * 0.4;
        if (sleepStage == 'AWAKE') {
          awakeMinutes += 5;
        } else {
          lightSleepMinutes += 5;
        }
      }

      final lightLevel = random.nextDouble() * 0.2; // แสงน้อย

      await database.insert('sleep_sensor_data', {
        'sleep_session_id': sessionId,
        'start_time': currentTime.toIso8601String(),
        'end_time': currentTime.add(const Duration(minutes: 5)).toIso8601String(),
        'duration': 5,
        'sleep_stage': sleepStage,
        'sleep_segment_type': sleepStage == 'AWAKE' ? 'AWAKE' : 'SLEEPING',
        'stage_confidence': stageConfidence,
        'heart_rate': null,
        'movement_level': movementLevel,
        'light_level': lightLevel,
        'data_source': 'test_data',
        'source_id': 'test_${currentTime.millisecondsSinceEpoch}',
        'is_interpolated': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    }

    // คำนวณ sleep score และ efficiency
    final totalMinutes = deepSleepMinutes + lightSleepMinutes + remSleepMinutes + awakeMinutes;
    final actualSleepMinutes = deepSleepMinutes + lightSleepMinutes + remSleepMinutes;
    final sleepEfficiency = totalMinutes > 0 ? (actualSleepMinutes / totalMinutes) : 0.0;
    final sleepScore = _calculateSleepScore(deepSleepMinutes, lightSleepMinutes, awakeMinutes, totalMinutes);

    // อัปเดต session
    await database.update(
      'sleep_sessions',
      {
        'total_deep_sleep': deepSleepMinutes,
        'total_light_sleep': lightSleepMinutes,
        'sleep_efficiency': sleepEfficiency,
        'sleep_score': sleepScore,
        'sleep_quality': _scoreToQuality(sleepScore),
      },
      where: 'id = ?',
      whereArgs: [sessionId],
    );

    debugPrint('    ├─ จุดข้อมูล: $intervals จุด');
    debugPrint('    ├─ นอนลึก: ${(deepSleepMinutes / 60).toStringAsFixed(1)}h');
    debugPrint('    ├─ นอนตื้น: ${(lightSleepMinutes / 60).toStringAsFixed(1)}h');
    debugPrint('    ├─ REM: ${(remSleepMinutes / 60).toStringAsFixed(1)}h');
    debugPrint('    └─ คะแนน: $sleepScore');
  }

  /// สร้างข้อมูลการนอนสำหรับวันนี้ (เพื่อทดสอบกราฟ real-time)
  /// สร้างข้อมูล 8 ชั่วโมงย้อนหลังจากตอนนี้
  Future<void> generateTodayRealtimeData() async {
    debugPrint('🧪 กำลังสร้างข้อมูล real-time สำหรับวันนี้...');

    try {
      final now = DateTime.now();
      final startTime = now.subtract(const Duration(hours: 8));

      // สร้าง session
      final sessionId = await _db.insertSleepSession({
        'start_time': startTime.toIso8601String(),
        'date': _formatDate(now),
        'created_at': DateTime.now().toIso8601String(),
      });

      // สร้างข้อมูลทุก 2 นาที (จะได้ 240 จุด)
      final database = await _db.database;
      final random = Random();

      for (int i = 0; i < 240; i++) {
        final currentTime = startTime.add(Duration(minutes: i * 2));
        final progressPercent = i / 240.0;

        // จำลองการนอนที่สมจริง
        String sleepStage;
        int confidence;
        int motion;

        if (progressPercent < 0.1) {
          sleepStage = 'LIGHT';
          confidence = 40 + random.nextInt(20);
          motion = 30 + random.nextInt(30);
        } else if (progressPercent < 0.35) {
          sleepStage = 'DEEP';
          confidence = 70 + random.nextInt(20);
          motion = 0 + random.nextInt(15);
        } else if (progressPercent < 0.7) {
          sleepStage = random.nextBool() ? 'DEEP' : 'REM';
          confidence = 75 + random.nextInt(20);
          motion = 5 + random.nextInt(20);
        } else if (progressPercent < 0.9) {
          sleepStage = 'LIGHT';
          confidence = 50 + random.nextInt(25);
          motion = 20 + random.nextInt(30);
        } else {
          sleepStage = 'AWAKE';
          confidence = 20 + random.nextInt(30);
          motion = 40 + random.nextInt(40);
        }

        final light = random.nextInt(20);

        await database.insert('sleep_sensor_data', {
          'sleep_session_id': sessionId,
          'start_time': currentTime.toIso8601String(),
          'end_time': currentTime.add(const Duration(minutes: 2)).toIso8601String(),
          'duration': 2,
          'sleep_stage': sleepStage,
          'sleep_segment_type': confidence >= 50 ? 'SLEEPING' : 'AWAKE',
          'stage_confidence': confidence / 100.0,
          'heart_rate': null,
          'movement_level': motion / 100.0,
          'light_level': light / 100.0,
          'data_source': 'test_realtime',
          'source_id': 'realtime_${currentTime.millisecondsSinceEpoch}',
          'is_interpolated': 0,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      debugPrint('✅ สร้างข้อมูล real-time สำเร็จ (240 จุด ใน 8 ชั่วโมง)');
      debugPrint('   กราฟควรแสดงข้อมูลทันที!');
    } catch (e) {
      debugPrint('❌ Error: $e');
    }
  }

  /// ลบข้อมูลทดสอบทั้งหมด
  Future<void> clearAllTestData() async {
    debugPrint('🗑️ กำลังลบข้อมูลทดสอบ...');
    
    try {
      final database = await _db.database;
      await database.delete('sleep_sensor_data');
      await database.delete('morning_moods');
      await database.delete('sleep_sessions');
      
      debugPrint('✅ ลบข้อมูลเสร็จสิ้น');
    } catch (e) {
      debugPrint('❌ Error: $e');
    }
  }

  /// แสดงสถิติข้อมูลที่มีในฐานข้อมูล
  Future<void> printDatabaseStats() async {
    debugPrint('📊 สถิติข้อมูลในฐานข้อมูล:');
    
    try {
      final database = await _db.database;
      
      final sessions = await database.query('sleep_sessions');
      final sensorData = await database.query('sleep_sensor_data');
      final moods = await database.query('morning_moods');
      
      debugPrint('   Sessions: ${sessions.length} รายการ');
      debugPrint('   Sensor Data: ${sensorData.length} จุดข้อมูล');
      debugPrint('   Morning Moods: ${moods.length} รายการ');
      
      if (sessions.isNotEmpty) {
        debugPrint('\n📅 Sessions ล่าสุด:');
        for (final session in sessions.take(3)) {
          final date = session['date'];
          final duration = (session['duration'] as int?) ?? 0;
          final score = (session['sleep_score'] as int?) ?? 0;
          debugPrint('   - $date: ${(duration / 60.0).toStringAsFixed(1)}h, คะแนน: $score');
        }
      }
    } catch (e) {
      debugPrint('❌ Error: $e');
    }
  }

  // Helper functions
  int _calculateSleepScore(int deep, int light, int awake, int total) {
    if (total <= 0) return 0;
    final deepPercentage = (deep.toDouble() / total.toDouble() * 100);
    final awakePercentage = (awake.toDouble() / total.toDouble() * 100);

    int score = 70;
    if (deepPercentage >= 15 && deepPercentage <= 30) {
      score += 15;
    } else if (deepPercentage > 10) {
      score += 5;
    }
    if (awakePercentage > 15) {
      score -= 20;
    } else if (awakePercentage > 10) {
      score -= 10;
    }

    return score.clamp(0, 100);
  }

  int _scoreToQuality(int score) {
    if (score >= 85) return 5;
    if (score >= 70) return 4;
    if (score >= 60) return 3;
    if (score >= 50) return 2;
    return 1;
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
