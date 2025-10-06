// lib/presentation/sleep_tracker/services/auto_sleep_tracker_service.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../data/db_helper.dart';
import 'sleep_api_service.dart';

/// ========================================
/// Service สำหรับติดตามการนอนอัตโนมัติ
/// ========================================
///
/// หน้าที่หลัก:
/// 1. ตรวจสอบเวลานอนจากเป้าหมายที่ตั้งไว้ (sleep_goal_schedules)
/// 2. เริ่มติดตามการนอนอัตโนมัติเมื่อถึงเวลา
/// 3. ตรวจจับว่าผู้ใช้นอนหลับจริงหรือไม่ (จาก confidence ของ API)
/// 4. บันทึกข้อมูลลง Database เมื่อตรวจพบว่านอนหลับแล้ว
///
/// การใช้งาน: เรียก start() ตอน app เริ่มทำงาน
///
class AutoSleepTrackerService {
  // ==================== Singleton Pattern ====================
  static final AutoSleepTrackerService _instance =
      AutoSleepTrackerService._internal();
  factory AutoSleepTrackerService() => _instance;
  AutoSleepTrackerService._internal();

  // ==================== Dependencies ====================
  final DatabaseHelper _db = DatabaseHelper();
  final SleepApiService _sleepApi = SleepApiService();

  // ==================== State Variables ====================
  Timer? _scheduleCheckTimer; // Timer สำหรับตรวจสอบเวลานอน
  StreamSubscription<SleepTrackingData>?
  _apiSubscription; // Subscribe ข้อมูลจาก API

  bool _isAutoTrackingEnabled = true; // เปิด/ปิดการติดตามอัตโนมัติ
  bool _isCurrentlyTracking = false; // กำลังติดตามอยู่หรือไม่
  bool _hasDetectedSleep = false; // ตรวจพบการนอนหลับแล้วหรือยัง

  DateTime? _trackingStartTime; // เวลาที่เริ่มติดตาม
  DateTime? _sleepDetectedTime; // เวลาที่ตรวจพบว่านอนหลับ
  int? _currentSessionId; // ID ของ session ที่กำลังบันทึก
  Map<String, dynamic>? _currentSchedule; // ตารางเวลาปัจจุบันที่ใช้ติดตาม

  // ข้อมูลสำหรับตรวจจับการนอนหลับ
  final List<int> _recentConfidenceScores = []; // เก็บ confidence ล่าสุด 10 ค่า
  static const int _sleepDetectionThreshold =
      40; // ถ้า confidence >= 40 = เริ่มนอนตื้น
  static const int _consecutiveSleepRequired = 2; // ต้องยืนยัน 2 ครั้งติดต่อกัน

  // เกณฑ์ตรวจจับการตื่น เพื่อปิด session อัตโนมัติเมื่อไม่มีเวลาตื่นในตาราง
  static const int _awakeDetectionThreshold =
      40; // confidence < 40 ถือว่า "ตื่น/เกือบตื่น"
  static const int _consecutiveAwakeRequired =
      5; // ต้องติดต่อกัน 5 ครั้งเพื่อยืนยันว่าตื่นแล้ว
  int _recentAwakeCount = 0; // นับจำนวนครั้งที่เป็นสถานะตื่นล่าสุด

  // ==================== Getters ====================
  bool get isAutoTrackingEnabled => _isAutoTrackingEnabled;
  bool get isCurrentlyTracking => _isCurrentlyTracking;
  bool get hasDetectedSleep => _hasDetectedSleep;
  DateTime? get trackingStartTime => _trackingStartTime;
  DateTime? get sleepDetectedTime => _sleepDetectedTime;

  /// ดึงข้อมูลการติดตามปัจจุบัน (สำหรับแสดงในกราฟ)
  SleepTrackingData getCurrentTrackingData() {
    final apiData = _sleepApi.getCurrentData();

    String status = 'ไม่ได้ติดตาม';
    if (_isCurrentlyTracking) {
      if (_hasDetectedSleep) {
        status = 'กำลังบันทึกการนอน';
      } else {
        status = 'กำลังตรวจจับการนอน';
      }
    }

    return SleepTrackingData(
      classificationHistory: apiData.classificationHistory,
      sleepSegments: apiData.sleepSegments,
      currentConfidence: apiData.currentConfidence,
      currentMotion: apiData.currentMotion,
      currentLight: apiData.currentLight,
      lastUpdate: apiData.lastUpdate,
      sleepStartTime: _sleepDetectedTime, // ใช้เวลาที่ตรวจพบว่านอนจริง
      status: status,
      isTracking: _isCurrentlyTracking,
      hasDetectedSleep: _hasDetectedSleep, // ส่งสถานะว่าตรวจพบการนอนหรือยัง
    );
  }

  // ==================== เริ่มต้น Service ====================

  /// เริ่มการทำงานของ Auto Sleep Tracker
  /// - ตรวจสอบเวลานอนทุก 1 นาที
  /// - Subscribe ข้อมูลจาก Sleep API
  Future<void> start() async {
    if (_scheduleCheckTimer != null) {
      debugPrint('[AutoSleepTracker] Service กำลังทำงานอยู่แล้ว');
      return;
    }

    debugPrint('[AutoSleepTracker] 🚀 เริ่มต้น Auto Sleep Tracker Service');

    // 1. ตรวจสอบเวลานอนทันที
    await _checkSleepSchedule();

    // 2. ตั้ง Timer ตรวจสอบทุก 1 นาที
    _scheduleCheckTimer = Timer.periodic(
      const Duration(minutes: 1),
      (timer) => _checkSleepSchedule(),
    );

    // 3. Subscribe ข้อมูลจาก Sleep API
    _subscribeToSleepApi();

    debugPrint('[AutoSleepTracker] ✅ Service เริ่มทำงานแล้ว');
  }

  /// หยุดการทำงานของ Service
  void stop() {
    debugPrint('[AutoSleepTracker] ⏹️ หยุด Auto Sleep Tracker Service');

    _scheduleCheckTimer?.cancel();
    _scheduleCheckTimer = null;

    _apiSubscription?.cancel();
    _apiSubscription = null;

    _isCurrentlyTracking = false;
  }

  /// เปิด/ปิดการติดตามอัตโนมัติ
  void setAutoTrackingEnabled(bool enabled) {
    _isAutoTrackingEnabled = enabled;
    debugPrint('[AutoSleepTracker] Auto Tracking: ${enabled ? "เปิด" : "ปิด"}');

    if (!enabled && _isCurrentlyTracking) {
      // ถ้าปิดการติดตามอัตโนมัติ และกำลังติดตามอยู่ ให้หยุด
      _stopTracking();
    }
  }

  // ==================== ตรวจสอบเวลานอน ====================

  /// ตรวจสอบว่าถึงเวลานอนหรือเวลาตื่นตามเป้าหมายหรือยัง
  Future<void> _checkSleepSchedule() async {
    if (!_isAutoTrackingEnabled) return;

    try {
      final now = DateTime.now();
      final currentWeekday = now.weekday; // 1=Monday, 7=Sunday
      final currentTimeMinutes = now.hour * 60 + now.minute;

      // ถ้ากำลังติดตามอยู่ ให้เช็คว่าถึงเวลาตื่นหรือยัง
      if (_isCurrentlyTracking) {
        await _checkWakeUpTime(currentTimeMinutes);
        return;
      }

      debugPrint(
        '[AutoSleepTracker] 🔍 ตรวจสอบเวลานอน: ${now.hour}:${now.minute.toString().padLeft(2, '0')} (วัน $currentWeekday)',
      );

      // ดึงตารางเวลานอนของวันนี้
      final schedules = await _db.getSchedulesByWeekday(currentWeekday);

      if (schedules.isEmpty) {
        debugPrint('[AutoSleepTracker] ไม่มีตารางเวลานอนสำหรับวันนี้');
        return;
      }

      // ตรวจสอบแต่ละตาราง
      for (final schedule in schedules) {
        final bedtimeMinutes = schedule['bedtime_minutes'] as int?;

        if (bedtimeMinutes == null) continue;

        // ตรวจสอบว่าถึงเวลานอนหรือยัง (ช่วง ±15 นาที)
        final timeDifference = (currentTimeMinutes - bedtimeMinutes).abs();

        if (timeDifference <= 15) {
          debugPrint(
            '[AutoSleepTracker] ⏰ ถึงเวลานอนแล้ว! (เป้าหมาย: ${_formatMinutesToTime(bedtimeMinutes)})',
          );

          // เริ่มติดตามการนอน
          await _startTracking(schedule);
          break;
        }
      }
    } catch (e) {
      debugPrint('[AutoSleepTracker] ❌ Error ตรวจสอบเวลานอน: $e');
    }
  }

  /// ตรวจสอบว่าถึงเวลาตื่นหรือยัง
  Future<void> _checkWakeUpTime(int currentTimeMinutes) async {
    if (_currentSchedule == null) return;

    try {
      final wakeupMinutes = _currentSchedule!['wakeup_minutes'] as int?;

      if (wakeupMinutes == null) {
        debugPrint('[AutoSleepTracker] ⚠️ ไม่มีเวลาตื่นที่กำหนดไว้');
        return;
      }

      // ตรวจสอบว่าถึงเวลาตื่นหรือยัง (ช่วง ±5 นาที)
      final timeDifference = (currentTimeMinutes - wakeupMinutes).abs();

      if (timeDifference <= 5) {
        debugPrint(
          '[AutoSleepTracker] ⏰ ถึงเวลาตื่นแล้ว! (เป้าหมาย: ${_formatMinutesToTime(wakeupMinutes)})',
        );

        // หยุดการติดตามอัตโนมัติ
        await _stopTracking();
      } else {
        // แสดง log ว่าอีกกี่นาทีจะถึงเวลาตื่น
        final minutesUntilWakeup = wakeupMinutes - currentTimeMinutes;
        if (minutesUntilWakeup > 0 && minutesUntilWakeup <= 60) {
          debugPrint(
            '[AutoSleepTracker] ⏰ อีก $minutesUntilWakeup นาทีจะถึงเวลาตื่น',
          );
        }
      }
    } catch (e) {
      debugPrint('[AutoSleepTracker] ❌ Error ตรวจสอบเวลาตื่น: $e');
    }
  }

  // ==================== เริ่ม/หยุดการติดตาม ====================

  /// เริ่มติดตามการนอน
  Future<void> _startTracking(Map<String, dynamic> schedule) async {
    if (_isCurrentlyTracking) return;

    debugPrint('[AutoSleepTracker] 🌙 เริ่มติดตามการนอน...');

    _isCurrentlyTracking = true;
    _hasDetectedSleep = false;
    _trackingStartTime = DateTime.now();
    _sleepDetectedTime = null;
    _currentSessionId = null;
    _currentSchedule = schedule; // เก็บตารางเวลาไว้เพื่อเช็คเวลาตื่น
    _recentConfidenceScores.clear();

    // แสดงข้อมูลเวลาตื่น
    final wakeupMinutes = schedule['wakeup_minutes'] as int?;
    if (wakeupMinutes != null) {
      debugPrint(
        '[AutoSleepTracker] ⏰ เวลาตื่นที่กำหนด: ${_formatMinutesToTime(wakeupMinutes)}',
      );
    }

    // เรียก Sleep API เพื่อเริ่มติดตาม
    final success = await _sleepApi.startTracking();

    if (!success) {
      debugPrint('[AutoSleepTracker] ❌ ไม่สามารถเริ่มติดตามได้');
      _isCurrentlyTracking = false;
      _currentSchedule = null;
      return;
    }

    debugPrint('[AutoSleepTracker] ✅ เริ่มติดตามการนอนแล้ว');

    // สร้าง sleep session ใหม่ในฐานข้อมูล (ยังไม่มีข้อมูลเต็ม)
    _currentSessionId = await _createInitialSleepSession(schedule);
  }

  /// หยุดการติดตาม
  Future<void> _stopTracking() async {
    if (!_isCurrentlyTracking) return;

    debugPrint('[AutoSleepTracker] ⏹️ หยุดการติดตาม');

    // หยุด Sleep API
    await _sleepApi.stopTracking();

    // ถ้าตรวจพบการนอนหลับแล้ว ให้อัปเดตข้อมูลใน Database
    if (_hasDetectedSleep && _currentSessionId != null) {
      await _finalizeSleepSession();
    } else if (_currentSessionId != null) {
      // ถ้ายังไม่ได้นอน แต่มี session แล้ว ให้ลบทิ้ง
      debugPrint('[AutoSleepTracker] ⚠️ ยกเลิก session เพราะไม่ได้นอนจริง');
      final db = await _db.database;
      await db.delete(
        'sleep_sessions',
        where: 'id = ?',
        whereArgs: [_currentSessionId],
      );
    }

    _isCurrentlyTracking = false;
    _hasDetectedSleep = false;
    _trackingStartTime = null;
    _sleepDetectedTime = null;
    _currentSessionId = null;
    _currentSchedule = null;
    _recentConfidenceScores.clear();
  }

  // ==================== Subscribe ข้อมูลจาก Sleep API ====================

  /// Subscribe ข้อมูลจาก Sleep API แบบ Real-time
  void _subscribeToSleepApi() {
    _apiSubscription = _sleepApi.dataStream.listen((data) {
      if (!_isCurrentlyTracking) return;

      // ตรวจสอบว่านอนหลับจริงหรือไม่
      _checkSleepDetection(data);

      // บันทึกข้อมูล sensor ลง Database (เฉพาะเมื่อตรวจพบว่านอนแล้ว)
      if (_hasDetectedSleep && _currentSessionId != null) {
        _saveSensorData(data);
        _saveSleepSegments(data);

        // ตรวจจับการตื่น: ถ้าหลังจากหลับแล้วพบว่า confidence ต่ำติดต่อกันหลายครั้ง ให้สรุป session อัตโนมัติ
        _checkAwakeAndFinalizeIfNeeded(data);
      }
    });
  }

  // ==================== ตรวจจับการนอนหลับ ====================

  /// ตรวจสอบว่าผู้ใช้นอนหลับจริงหรือไม่
  /// - ใช้ค่า confidence จาก Google Sleep API
  /// - ถ้า confidence >= 40 ติดต่อกัน 2 ครั้ง = เริ่มนอนแล้ว (นอนตื้น)
  void _checkSleepDetection(SleepTrackingData data) {
    if (_hasDetectedSleep) return; // ตรวจพบแล้ว ไม่ต้องตรวจอีก

    final confidence = data.currentConfidence;
    if (confidence == null) return;

    // เพิ่มค่า confidence ล่าสุด
    _recentConfidenceScores.add(confidence);

    // เก็บแค่ 10 ค่าล่าสุด
    if (_recentConfidenceScores.length > 10) {
      _recentConfidenceScores.removeAt(0);
    }

    debugPrint(
      '[AutoSleepTracker] 📊 Confidence: $confidence (ค่าล่าสุด: $_recentConfidenceScores)',
    );

    // ตรวจสอบว่านอนหลับติดต่อกัน 3 ครั้งหรือไม่
    if (_recentConfidenceScores.length >= _consecutiveSleepRequired) {
      final recentScores = _recentConfidenceScores.sublist(
        _recentConfidenceScores.length - _consecutiveSleepRequired,
      );

      final allAboveThreshold = recentScores.every(
        (score) => score >= _sleepDetectionThreshold,
      );

      if (allAboveThreshold) {
        _onSleepDetected();
      }
    }
  }

  /// เมื่อตรวจพบว่าผู้ใช้นอนหลับแล้ว
  void _onSleepDetected() {
    _hasDetectedSleep = true;
    _sleepDetectedTime = DateTime.now();
    _recentAwakeCount = 0; // รีเซ็ตตัวนับการตื่นเมื่อเพิ่งตรวจพบนอนหลับ

    debugPrint(
      '[AutoSleepTracker] 😴 ตรวจพบการนอนหลับ! เวลา: $_sleepDetectedTime',
    );

    // อัปเดต sleep session ว่าเริ่มนอนจริงเมื่อไหร่
    if (_currentSessionId != null) {
      _updateSleepStartTime();
    }
  }

  /// ตรวจจับการตื่นหลังจากเคยตรวจพบว่าหลับแล้ว
  /// - ถ้า confidence < _awakeDetectionThreshold ติดต่อกัน >= _consecutiveAwakeRequired จะหยุดติดตามและสรุปผล
  void _checkAwakeAndFinalizeIfNeeded(SleepTrackingData data) {
    final confidence = data.currentConfidence;
    if (confidence == null) return;

    if (confidence < _awakeDetectionThreshold) {
      _recentAwakeCount++;
    } else {
      _recentAwakeCount = 0;
    }

    if (_recentAwakeCount >= _consecutiveAwakeRequired) {
      debugPrint(
        '[AutoSleepTracker] ☀️ ตรวจพบว่าตื่นต่อเนื่อง $_recentAwakeCount ครั้ง → สรุป session อัตโนมัติ',
      );
      // เรียกหยุดติดตามเพื่อให้เข้าสู่กระบวนการ finalize
      // ใช้ microtask ป้องกันการ re-entrancy ภายใน listener
      Future.microtask(() async {
        await _stopTracking();
        // หลังจากหยุดแล้ว ให้เริ่มติดตามใหม่ทันทีเพื่อจับการหลับต่อ
        _startNewTrackingSessionIfInSleepWindow();
      });
    }
  }

  /// เริ่มติดตามใหม่หากยังอยู่ในช่วงเวลานอนเป้าหมาย
  Future<void> _startNewTrackingSessionIfInSleepWindow() async {
    if (!_isAutoTrackingEnabled) return;

    try {
      final now = DateTime.now();
      final currentWeekday = now.weekday;
      final currentTimeMinutes = now.hour * 60 + now.minute;

      // ดึงตารางเวลานอนของวันนี้
      final schedules = await _db.getSchedulesByWeekday(currentWeekday);

      if (schedules.isEmpty) {
        debugPrint(
          '[AutoSleepTracker] ไม่มีตารางเวลานอนสำหรับวันนี้ - ไม่เริ่มติดตามใหม่',
        );
        return;
      }

      // ตรวจสอบว่ายังอยู่ในช่วงเวลานอนหรือไม่ (bedtime ±30 นาที)
      for (final schedule in schedules) {
        final bedtimeMinutes = schedule['bedtime_minutes'] as int?;
        final wakeupMinutes = schedule['wakeup_minutes'] as int?;

        if (bedtimeMinutes == null) continue;

        // ตรวจสอบว่ายังอยู่ในช่วงเวลานอน (bedtime ถึง wakeup หรือ bedtime+30 นาที)
        final bedtimeEndMinutes = wakeupMinutes ?? (bedtimeMinutes + 30);
        final isInSleepWindow =
            currentTimeMinutes >= bedtimeMinutes &&
            currentTimeMinutes <= bedtimeEndMinutes;

        if (isInSleepWindow) {
          debugPrint(
            '[AutoSleepTracker] 🌙 ยังอยู่ในช่วงเวลานอน → เริ่มติดตามใหม่',
          );
          await _startTracking(schedule);
          return;
        }
      }

      debugPrint(
        '[AutoSleepTracker] ⏰ ไม่อยู่ในช่วงเวลานอนแล้ว - ไม่เริ่มติดตามใหม่',
      );
    } catch (e) {
      debugPrint('[AutoSleepTracker] ❌ Error เริ่มติดตามใหม่: $e');
    }
  }

  // ==================== บันทึกข้อมูลลง Database ====================

  /// สร้าง sleep session เริ่มต้น (ยังไม่มีข้อมูลเต็ม)
  Future<int> _createInitialSleepSession(Map<String, dynamic> schedule) async {
    try {
      final sessionId = await _db.insertSleepSession({
        'sleep_goal_id': schedule['sleep_goal_id'],
        'start_time': _trackingStartTime!.toIso8601String(),
        'date': _formatDate(_trackingStartTime!),
        'created_at': DateTime.now().toIso8601String(),
      });

      debugPrint('[AutoSleepTracker] 💾 สร้าง Sleep Session ID: $sessionId');
      return sessionId;
    } catch (e) {
      debugPrint('[AutoSleepTracker] ❌ Error สร้าง session: $e');
      return -1;
    }
  }

  /// อัปเดตเวลาเริ่มนอนจริง (เมื่อตรวจพบว่านอนหลับแล้ว)
  Future<void> _updateSleepStartTime() async {
    if (_currentSessionId == null || _sleepDetectedTime == null) return;

    try {
      final db = await _db.database;
      await db.update(
        'sleep_sessions',
        {'start_time': _sleepDetectedTime!.toIso8601String()},
        where: 'id = ?',
        whereArgs: [_currentSessionId],
      );

      debugPrint(
        '[AutoSleepTracker] 💾 อัปเดตเวลาเริ่มนอน: $_sleepDetectedTime',
      );
    } catch (e) {
      debugPrint('[AutoSleepTracker] ❌ Error อัปเดตเวลาเริ่มนอน: $e');
    }
  }

  /// บันทึกข้อมูล sensor แต่ละจุดลง Database
  /// บันทึกข้อมูลครบทุกฟิลด์ที่ได้จาก Google Sleep API
  Future<void> _saveSensorData(SleepTrackingData data) async {
    if (_currentSessionId == null) return;
    if (data.classificationHistory.isEmpty) return;

    try {
      final db = await _db.database;

      // เอาข้อมูลล่าสุด
      final latestData = data.classificationHistory.first;
      final timestamp = latestData['t'] as int;
      final confidence = latestData['c'] as int;
      final motion = latestData['m'] as int;
      final light = latestData['l'] as int? ?? 0;

      final startTime = DateTime.fromMillisecondsSinceEpoch(timestamp);

      // ตรวจสอบว่าบันทึกข้อมูลนี้แล้วหรือยัง (ไม่ให้ซ้ำ)
      final existing = await db.query(
        'sleep_sensor_data',
        where: 'sleep_session_id = ? AND start_time = ?',
        whereArgs: [_currentSessionId, startTime.toIso8601String()],
      );

      if (existing.isNotEmpty) return; // มีข้อมูลนี้แล้ว

      // คำนวณ sleep_stage จาก confidence
      String sleepStage = _determineSleepStage(confidence);

      // บันทึกข้อมูล sensor ครบทุกฟิลด์
      await db.insert('sleep_sensor_data', {
        'sleep_session_id': _currentSessionId,
        'start_time': startTime.toIso8601String(),
        'end_time': null, // จะอัปเดตในครั้งถัดไปหรือเมื่อจบ session
        'duration': null, // คำนวณจาก end_time - start_time
        'sleep_stage': sleepStage, // AWAKE, LIGHT, DEEP, REM
        'sleep_segment_type': _determineSleepSegment(
          confidence,
          motion,
        ), // SLEEPING, AWAKE
        'stage_confidence': confidence / 100.0, // แปลงเป็น 0.0-1.0
        'heart_rate': null, // Google Sleep API ไม่ให้ข้อมูล heart rate
        'movement_level': motion / 100.0, // แปลงเป็น 0.0-1.0
        'light_level': light / 100.0, // แปลงเป็น 0.0-1.0
        'data_source': 'google_sleep_api',
        'source_id': 'classify_${timestamp}', // ID เฉพาะสำหรับข้อมูลนี้
        'is_interpolated': 0, // ข้อมูลจริงจาก API ไม่ใช่ค่าประมาณ
        'created_at': DateTime.now().toIso8601String(),
      });

      debugPrint(
        '[AutoSleepTracker] 💾 บันทึก Sensor Data: stage=$sleepStage, confidence=$confidence, motion=$motion, light=$light',
      );
    } catch (e) {
      debugPrint('[AutoSleepTracker] ❌ Error บันทึก sensor data: $e');
    }
  }

  /// กำหนด Sleep Stage จากค่า confidence
  /// - AWAKE: confidence < 40 (ตื่นหรือเกือบตื่น)
  /// - LIGHT: confidence 40-69 (นอนตื้น)
  /// - DEEP: confidence 70-89 (นอนลึก)
  /// - REM: confidence >= 90 (นอนหลับสนิท/REM)
  String _determineSleepStage(int confidence) {
    if (confidence < 40) return 'AWAKE';
    if (confidence < 70) return 'LIGHT';
    if (confidence < 90) return 'DEEP';
    return 'REM';
  }

  /// กำหนด Sleep Segment Type
  /// - SLEEPING: confidence >= 50 และ motion < 50
  /// - AWAKE: อื่นๆ
  String _determineSleepSegment(int confidence, int motion) {
    if (confidence >= 50 && motion < 50) {
      return 'SLEEPING';
    }
    return 'AWAKE';
  }

  /// บันทึกข้อมูล Sleep Segments จาก API
  /// Segments คือช่วงการนอนที่ Google Sleep API วิเคราะห์แล้ว
  Future<void> _saveSleepSegments(SleepTrackingData data) async {
    if (_currentSessionId == null) return;
    if (data.sleepSegments.isEmpty) return;

    try {
      final db = await _db.database;

      // บันทึกแต่ละ segment
      for (final segment in data.sleepSegments) {
        final startMillis = segment['startMillis'] as int?;
        final endMillis = segment['endMillis'] as int?;

        if (startMillis == null || endMillis == null) continue;
        if (startMillis <= 0 || endMillis <= 0) continue;

        final startTime = DateTime.fromMillisecondsSinceEpoch(startMillis);
        final endTime = DateTime.fromMillisecondsSinceEpoch(endMillis);
        final duration = ((endMillis - startMillis) / 60000)
            .round(); // แปลงเป็นนาที

        // ตรวจสอบว่ามี segment นี้แล้วหรือยัง
        final existing = await db.query(
          'sleep_sensor_data',
          where: 'sleep_session_id = ? AND source_id = ?',
          whereArgs: [_currentSessionId, 'segment_$startMillis'],
        );

        if (existing.isNotEmpty) continue; // มีแล้ว

        // ดึงข้อมูลจาก segment
        final segmentType =
            segment['segmentType'] as String? ??
            segment['type'] as String? ??
            'UNKNOWN';
        final status = segment['status'] as int? ?? 0;

        // แปลง segmentType เป็น sleep_stage
        String sleepStage = _convertSegmentTypeToStage(segmentType, status);
        String sleepSegmentType = _convertSegmentTypeToSegment(segmentType);

        // บันทึก segment
        await db.insert('sleep_sensor_data', {
          'sleep_session_id': _currentSessionId,
          'start_time': startTime.toIso8601String(),
          'end_time': endTime.toIso8601String(),
          'duration': duration,
          'sleep_stage': sleepStage,
          'sleep_segment_type': sleepSegmentType,
          'stage_confidence': status / 100.0, // ใช้ status เป็น confidence
          'heart_rate': null,
          'movement_level': null,
          'light_level': null,
          'data_source': 'google_sleep_api_segment',
          'source_id': 'segment_$startMillis',
          'is_interpolated': 0,
          'created_at': DateTime.now().toIso8601String(),
        });

        debugPrint(
          '[AutoSleepTracker] 💾 บันทึก Sleep Segment: type=$segmentType, duration=$duration นาที',
        );
      }
    } catch (e) {
      debugPrint('[AutoSleepTracker] ❌ Error บันทึก sleep segments: $e');
    }
  }

  /// แปลง Segment Type จาก Google Sleep API เป็น Sleep Stage
  String _convertSegmentTypeToStage(String segmentType, int status) {
    final type = segmentType.toUpperCase();

    if (type.contains('LIGHT')) return 'LIGHT';
    if (type.contains('DEEP')) return 'DEEP';
    if (type.contains('REM')) return 'REM';
    if (type.contains('AWAKE')) return 'AWAKE';

    // ถ้าไม่ระบุ ใช้ status แทน
    if (status >= 70) return 'DEEP';
    if (status >= 40) return 'LIGHT';
    return 'AWAKE';
  }

  /// แปลง Segment Type เป็น Sleep Segment Type
  String _convertSegmentTypeToSegment(String segmentType) {
    final type = segmentType.toUpperCase();

    if (type.contains('AWAKE') || type.contains('OUT_OF_BED')) {
      return 'AWAKE';
    }
    return 'SLEEPING';
  }

  /// สรุปและปิด sleep session (เมื่อหยุดติดตาม)
  Future<void> _finalizeSleepSession() async {
    if (_currentSessionId == null) return;

    try {
      final db = await _db.database;
      final endTime = DateTime.now();

      // คำนวณระยะเวลาการนอน
      final duration = _sleepDetectedTime != null
          ? endTime.difference(_sleepDetectedTime!).inMinutes
          : 0;

      // ดึงข้อมูล sensor ทั้งหมดของ session นี้
      final sensorData = await db.query(
        'sleep_sensor_data',
        where: 'sleep_session_id = ?',
        whereArgs: [_currentSessionId],
        orderBy: 'start_time ASC',
      );

      // คำนวณสถิติการนอน
      final analytics = _calculateSleepAnalytics(sensorData);
      final sleepScore = _calculateSleepScore(sensorData);
      final sleepQuality = _calculateSleepQuality(sleepScore);

      // อัปเดต session
      await db.update(
        'sleep_sessions',
        {
          'end_time': endTime.toIso8601String(),
          'duration': duration,
          'sleep_score': sleepScore,
          'sleep_quality': sleepQuality,
          'total_deep_sleep': analytics['deepSleepMinutes'],
          'total_light_sleep': analytics['lightSleepMinutes'],
          'sleep_efficiency': analytics['sleepEfficiency'],
        },
        where: 'id = ?',
        whereArgs: [_currentSessionId],
      );

      // บันทึกข้อมูลวิเคราะห์ลงตาราง sleep_analytics
      await db.insert('sleep_analytics', {
        'sleep_session_id': _currentSessionId,
        'analysis_type': 'session_summary',
        'time_period': 'full_session',
        'deep_sleep_minutes': analytics['deepSleepMinutes'],
        'light_sleep_minutes': analytics['lightSleepMinutes'],
        'rem_sleep_minutes': analytics['remSleepMinutes'],
        'awake_minutes': analytics['awakeMinutes'],
        'avg_heart_rate': null, // Google Sleep API ไม่ให้ข้อมูล heart rate
        'movement_count': analytics['movementCount'],
        'created_at': DateTime.now().toIso8601String(),
      });

      debugPrint('[AutoSleepTracker] 💾 สรุป Sleep Session:');
      debugPrint('  - ระยะเวลา: $duration นาที');
      debugPrint('  - คะแนน: $sleepScore');
      debugPrint('  - นอนลึก: ${analytics['deepSleepMinutes']} นาที');
      debugPrint('  - นอนตื้น: ${analytics['lightSleepMinutes']} นาที');
      debugPrint('  - REM: ${analytics['remSleepMinutes']} นาที');
      debugPrint('  - ตื่น: ${analytics['awakeMinutes']} นาที');
    } catch (e) {
      debugPrint('[AutoSleepTracker] ❌ Error สรุป session: $e');
    }
  }

  // ==================== Helper Functions ====================

  /// คำนวณสถิติการนอนแบบละเอียด
  Map<String, dynamic> _calculateSleepAnalytics(
    List<Map<String, dynamic>> sensorData,
  ) {
    if (sensorData.isEmpty) {
      return {
        'deepSleepMinutes': 0,
        'lightSleepMinutes': 0,
        'remSleepMinutes': 0,
        'awakeMinutes': 0,
        'movementCount': 0,
        'sleepEfficiency': 0.0,
      };
    }

    int deepSleepMinutes = 0;
    int lightSleepMinutes = 0;
    int remSleepMinutes = 0;
    int awakeMinutes = 0;
    int movementCount = 0;

    for (final data in sensorData) {
      final sleepStage = data['sleep_stage'] as String? ?? 'UNKNOWN';
      final duration =
          data['duration'] as int? ?? 1; // ถ้าไม่มี duration ให้ถือว่า 1 นาที
      final movementLevel = data['movement_level'] as double? ?? 0;

      // นับจำนวนนาทีแต่ละ stage
      switch (sleepStage) {
        case 'DEEP':
          deepSleepMinutes += duration;
          break;
        case 'LIGHT':
          lightSleepMinutes += duration;
          break;
        case 'REM':
          remSleepMinutes += duration;
          break;
        case 'AWAKE':
          awakeMinutes += duration;
          break;
      }

      // นับจำนวนครั้งที่มีการเคลื่อนไหว (movement > 0.3)
      if (movementLevel > 0.3) {
        movementCount++;
      }
    }

    // คำนวณ sleep efficiency (เวลานอนจริง / เวลาทั้งหมด)
    final totalMinutes =
        deepSleepMinutes + lightSleepMinutes + remSleepMinutes + awakeMinutes;
    final actualSleepMinutes =
        deepSleepMinutes + lightSleepMinutes + remSleepMinutes;
    final sleepEfficiency = totalMinutes > 0
        ? (actualSleepMinutes / totalMinutes)
        : 0.0;

    return {
      'deepSleepMinutes': deepSleepMinutes,
      'lightSleepMinutes': lightSleepMinutes,
      'remSleepMinutes': remSleepMinutes,
      'awakeMinutes': awakeMinutes,
      'movementCount': movementCount,
      'sleepEfficiency': sleepEfficiency,
    };
  }

  /// คำนวณคะแนนการนอน (0-100)
  int _calculateSleepScore(List<Map<String, dynamic>> sensorData) {
    if (sensorData.isEmpty) return 0;

    double totalConfidence = 0;
    int count = 0;

    for (final data in sensorData) {
      final confidence = data['stage_confidence'] as double? ?? 0;
      totalConfidence += confidence;
      count++;
    }

    final avgConfidence = count > 0 ? totalConfidence / count : 0;
    return (avgConfidence * 100).round();
  }

  /// คำนวณคุณภาพการนอน (1-5)
  int _calculateSleepQuality(int sleepScore) {
    if (sleepScore >= 80) return 5; // ดีมาก
    if (sleepScore >= 60) return 4; // ดี
    if (sleepScore >= 40) return 3; // ปานกลาง
    if (sleepScore >= 20) return 2; // พอใช้
    return 1; // ควรปรับปรุง
  }

  /// แปลงนาทีเป็นเวลา (เช่น 1320 -> "22:00")
  String _formatMinutesToTime(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  /// แปลง DateTime เป็น date string (yyyy-MM-dd)
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// ปิด service
  void dispose() {
    stop();
  }
}
