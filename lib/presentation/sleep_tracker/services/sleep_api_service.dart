// lib/presentation/sleep_tracker/services/sleep_api_service.dart
import 'dart:async';
import 'package:flutter/services.dart';

/// Service สำหรับจัดการการดึงข้อมูลจาก Google Sleep API
/// ใช้ Singleton pattern เพื่อให้ทุกหน้าใช้ instance เดียวกัน
class SleepApiService {
  // Singleton instance
  static final SleepApiService _instance = SleepApiService._internal();
  factory SleepApiService() => _instance;
  SleepApiService._internal();

  // Channels สำหรับเชื่อมต่อกับ Native Code
  static const MethodChannel _methodChannel = MethodChannel('sleep_api/methods');
  static const EventChannel _eventChannel = EventChannel('sleep_api/events');

  // Stream subscription
  StreamSubscription? _eventSubscription;

  // ข้อมูลการติดตามปัจจุบัน
  final List<Map<String, dynamic>> _classificationHistory = [];
  final List<Map<String, dynamic>> _sleepSegments = [];
  
  int? _currentConfidence;
  int? _currentMotion;
  int? _currentLight;
  DateTime? _lastUpdate;
  DateTime? _sleepStartTime;
  String _status = 'ไม่ได้ติดตาม';
  bool _isTracking = false;

  // Stream controller สำหรับส่งข้อมูลไปยัง listeners
  final StreamController<SleepTrackingData> _dataController = 
      StreamController<SleepTrackingData>.broadcast();

  // Getters
  bool get isTracking => _isTracking;
  String get status => _status;
  DateTime? get sleepStartTime => _sleepStartTime;
  List<Map<String, dynamic>> get classificationHistory => List.unmodifiable(_classificationHistory);
  List<Map<String, dynamic>> get sleepSegments => List.unmodifiable(_sleepSegments);
  
  /// Stream สำหรับ listen การเปลี่ยนแปลงข้อมูล
  Stream<SleepTrackingData> get dataStream => _dataController.stream;

  /// ตรวจสอบ permission
  Future<bool> checkPermission() async {
    try {
      final hasPermission = await _methodChannel.invokeMethod<bool>('checkPermission');
      return hasPermission == true;
    } catch (e) {
      print('Error checking permission: $e');
      return false;
    }
  }

  /// ขอ permission
  Future<void> requestPermission() async {
    try {
      await _methodChannel.invokeMethod('requestPermission');
    } catch (e) {
      print('Error requesting permission: $e');
    }
  }

  /// ตรวจสอบและขอ permission ถ้าจำเป็น
  Future<bool> ensurePermission() async {
    final hasPermission = await checkPermission();
    if (!hasPermission) {
      await requestPermission();
      return await checkPermission();
    }
    return true;
  }

  /// เริ่มการติดตามการนอน
  Future<bool> startTracking() async {
    if (_isTracking) {
      print('Already tracking');
      return true;
    }

    try {
      _status = 'กำลังขออนุญาต...';
      _notifyListeners();

      // ตรวจสอบ permission
      final hasPermission = await ensurePermission();
      if (!hasPermission) {
        _status = 'ไม่มีสิทธิ์เข้าถึง';
        _notifyListeners();
        return false;
      }

      _status = 'กำลังเริ่มติดตาม...';
      _notifyListeners();

      // เริ่มการติดตาม
      await _methodChannel.invokeMethod('startSleepTracking');
      _sleepStartTime = DateTime.now();
      _isTracking = true;
      _status = 'กำลังติดตามการนอน';

      // เริ่ม listen events
      _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
        _handleEventData,
        onError: _handleError,
        cancelOnError: false,
      );

      _notifyListeners();
      print('Sleep tracking started at $_sleepStartTime');
      return true;
    } catch (e) {
      print('Error starting tracking: $e');
      _status = 'เกิดข้อผิดพลาด: $e';
      _isTracking = false;
      _notifyListeners();
      return false;
    }
  }

  /// หยุดการติดตามการนอน
  Future<void> stopTracking() async {
    if (!_isTracking) {
      return;
    }

    try {
      await _methodChannel.invokeMethod('stopSleepTracking');
      await _eventSubscription?.cancel();
      _eventSubscription = null;
      
      _isTracking = false;
      _status = 'หยุดการติดตาม';
      _sleepStartTime = null;

      _notifyListeners();
      print('Sleep tracking stopped');
    } catch (e) {
      print('Error stopping tracking: $e');
    }
  }

  /// จัดการข้อมูลที่ได้รับจาก Event Channel
  void _handleEventData(dynamic event) {
    if (event is! Map) return;

    try {
      final eventData = Map<String, dynamic>.from(event);
      final type = eventData['type'] as String?;

      if (type == 'classify') {
        _handleClassificationData(eventData);
      } else if (type == 'segment') {
        _handleSegmentData(eventData);
      }
    } catch (e) {
      print('Error handling event data: $e');
    }
  }

  /// จัดการข้อมูล Classification
  void _handleClassificationData(Map<String, dynamic> data) {
    _currentConfidence = data['confidence'] as int?;
    _currentMotion = data['motion'] as int?;
    _currentLight = data['light'] as int?;

    final timestamp = data['timestampMillis'] as int?;
    if (timestamp != null) {
      _lastUpdate = DateTime.fromMillisecondsSinceEpoch(timestamp);

      // บันทึกประวัติ - ใช้ format เดียวกับที่กราฟต้องการ
      _classificationHistory.insert(0, {
        't': timestamp,
        'c': _currentConfidence ?? 0,
        'm': _currentMotion ?? 0,
        'l': _currentLight ?? 0,
      });

      // ลบข้อมูลเก่าที่เกิน 8 ชั่วโมง
      final cutoffTime = DateTime.now().millisecondsSinceEpoch - 
          const Duration(hours: 8).inMilliseconds;
      _classificationHistory.removeWhere((entry) => 
          (entry['t'] as int) < cutoffTime);

      // จำกัดจำนวนข้อมูลไม่ให้เกิน 1000 records
      if (_classificationHistory.length > 1000) {
        _classificationHistory.removeRange(1000, _classificationHistory.length);
      }
    }

    _notifyListeners();
  }

  /// จัดการข้อมูล Segment
  void _handleSegmentData(Map<String, dynamic> data) {
    _sleepSegments.insert(0, data);
    
    // จำกัดจำนวน segment ไม่เกิน 20
    if (_sleepSegments.length > 20) {
      _sleepSegments.removeLast();
    }

    _notifyListeners();
  }

  /// จัดการ error
  void _handleError(dynamic error) {
    print('Sleep tracking error: $error');
    _status = 'เกิดข้อผิดพลาด: $error';
    _notifyListeners();
  }

  /// แจ้งเตือน listeners
  void _notifyListeners() {
    if (!_dataController.isClosed) {
      _dataController.add(getCurrentData());
    }
  }

  /// ดึงข้อมูลปัจจุบัน
  SleepTrackingData getCurrentData() {
    return SleepTrackingData(
      classificationHistory: List.from(_classificationHistory),
      sleepSegments: List.from(_sleepSegments),
      currentConfidence: _currentConfidence,
      currentMotion: _currentMotion,
      currentLight: _currentLight,
      lastUpdate: _lastUpdate,
      sleepStartTime: _sleepStartTime,
      status: _status,
      isTracking: _isTracking,
      hasDetectedSleep: false, // SleepApiService ไม่มีการตรวจจับ ให้ใช้ AutoSleepTrackerService แทน
    );
  }

  /// ล้างข้อมูลทั้งหมด
  void clearData() {
    _classificationHistory.clear();
    _sleepSegments.clear();
    _currentConfidence = null;
    _currentMotion = null;
    _currentLight = null;
    _lastUpdate = null;
    _sleepStartTime = null;
    _notifyListeners();
  }

  /// ปิด service
  void dispose() {
    stopTracking();
    _dataController.close();
  }
}

/// คลาสสำหรับเก็บข้อมูลการติดตามการนอน
class SleepTrackingData {
  final List<Map<String, dynamic>> classificationHistory;
  final List<Map<String, dynamic>> sleepSegments;
  final int? currentConfidence;
  final int? currentMotion;
  final int? currentLight;
  final DateTime? lastUpdate;
  final DateTime? sleepStartTime;
  final String status;
  final bool isTracking;
  final bool hasDetectedSleep; // เพิ่ม: ตรวจพบว่านอนจริงหรือยัง

  SleepTrackingData({
    required this.classificationHistory,
    required this.sleepSegments,
    this.currentConfidence,
    this.currentMotion,
    this.currentLight,
    this.lastUpdate,
    this.sleepStartTime,
    required this.status,
    required this.isTracking,
    this.hasDetectedSleep = false, // ค่าเริ่มต้นเป็น false
  });

  /// คำนวณคุณภาพการนอน
  String get sleepQuality {
    if (currentConfidence == null) return 'กำลังวิเคราะห์';
    if (currentConfidence! >= 80) return 'หลับสนิท';
    if (currentConfidence! >= 60) return 'หลับดี';
    if (currentConfidence! >= 40) return 'หลับพอใช้';
    if (currentConfidence! >= 20) return 'หลับไม่สนิท';
    return 'ตื่นหรือเกือบตื่น';
  }

  /// สีของคุณภาพการนอน
  int get sleepQualityColorValue {
    if (currentConfidence == null) return 0xFF9E9E9E;
    if (currentConfidence! >= 80) return 0xFF4CAF50;
    if (currentConfidence! >= 60) return 0xFF8BC34A;
    if (currentConfidence! >= 40) return 0xFFFFC107;
    if (currentConfidence! >= 20) return 0xFFFF9800;
    return 0xFFFF5252;
  }

  /// คำนวณระดับการเคลื่อนไหว
  String get activityLevel {
    if (currentMotion == null) return '-';
    if (currentMotion! >= 80) return 'เคลื่อนไหวมาก';
    if (currentMotion! >= 60) return 'เคลื่อนไหวปานกลาง';
    if (currentMotion! >= 30) return 'เคลื่อนไหวเล็กน้อย';
    return 'นิ่งสนิท';
  }

  /// คำนวณระดับแสง
  String get environmentLight {
    if (currentLight == null) return '-';
    if (currentLight! >= 70) return 'สว่าง';
    if (currentLight! >= 30) return 'สว่างพอสมควร';
    return 'มืด';
  }

  /// คำนวณระยะเวลาการนอนทั้งหมด
  Duration get totalSleepDuration {
    if (sleepSegments.isEmpty) return Duration.zero;

    int totalMillis = 0;
    for (final segment in sleepSegments) {
      final start = segment['startMillis'] as int?;
      final end = segment['endMillis'] as int?;
      if (start != null && end != null && start > 0 && end > 0) {
        totalMillis += (end - start);
      }
    }

    return Duration(milliseconds: totalMillis);
  }

  /// แปลง Duration เป็น String
  String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) {
      return '$hours ชม. $minutes นาที';
    }
    return '$minutes นาที';
  }
}
