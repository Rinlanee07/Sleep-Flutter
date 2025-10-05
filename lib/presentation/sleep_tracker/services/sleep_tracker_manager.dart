// lib/presentation/sleep_tracker/services/sleep_tracker_manager.dart
import 'package:flutter/material.dart';
import 'auto_sleep_tracker_service.dart';
import 'sleep_api_service.dart';

/// ========================================
/// Manager สำหรับจัดการ Sleep Tracking Services
/// ========================================
/// 
/// ไฟล์นี้เป็นตัวกลางในการจัดการ Services ทั้งหมดที่เกี่ยวกับการติดตามการนอน
/// - AutoSleepTrackerService: ติดตามอัตโนมัติตามเวลาที่ตั้งไว้
/// - SleepApiService: จัดการการเชื่อมต่อกับ Google Sleep API
/// 
/// วิธีใช้งาน:
/// 1. เรียก initialize() ใน main.dart หรือ app startup
/// 2. Service จะทำงานอัตโนมัติในพื้นหลัง
/// 3. เรียก dispose() เมื่อปิดแอพ
/// 
class SleepTrackerManager {
  // ==================== Singleton Pattern ====================
  static final SleepTrackerManager _instance = SleepTrackerManager._internal();
  factory SleepTrackerManager() => _instance;
  SleepTrackerManager._internal();

  // ==================== Services ====================
  final AutoSleepTrackerService _autoTracker = AutoSleepTrackerService();
  final SleepApiService _sleepApi = SleepApiService();

  // ==================== State ====================
  bool _isInitialized = false;

  // ==================== Getters ====================
  bool get isInitialized => _isInitialized;
  AutoSleepTrackerService get autoTracker => _autoTracker;
  SleepApiService get sleepApi => _sleepApi;

  // ==================== เริ่มต้น Manager ====================
  
  /// เริ่มต้น Sleep Tracker Manager
  /// - เรียกฟังก์ชันนี้ใน main.dart หรือ app startup
  /// - จะเริ่ม Auto Sleep Tracker Service อัตโนมัติ
  Future<void> initialize() async {
    if (_isInitialized) {
      debugPrint('[SleepTrackerManager] ⚠️ Manager ถูก initialize แล้ว');
      return;
    }

    debugPrint('[SleepTrackerManager] 🚀 กำลัง Initialize Sleep Tracker Manager...');

    try {
      // เริ่ม Auto Sleep Tracker Service
      await _autoTracker.start();
      
      _isInitialized = true;
      debugPrint('[SleepTrackerManager] ✅ Initialize สำเร็จ');
    } catch (e) {
      debugPrint('[SleepTrackerManager] ❌ Error ระหว่าง initialize: $e');
    }
  }

  // ==================== การจัดการ Auto Tracking ====================
  
  /// เปิดการติดตามอัตโนมัติ
  void enableAutoTracking() {
    _autoTracker.setAutoTrackingEnabled(true);
    debugPrint('[SleepTrackerManager] ✅ เปิดการติดตามอัตโนมัติ');
  }

  /// ปิดการติดตามอัตโนมัติ
  void disableAutoTracking() {
    _autoTracker.setAutoTrackingEnabled(false);
    debugPrint('[SleepTrackerManager] ⏹️ ปิดการติดตามอัตโนมัติ');
  }

  /// ตรวจสอบว่าเปิดการติดตามอัตโนมัติหรือไม่
  bool isAutoTrackingEnabled() {
    return _autoTracker.isAutoTrackingEnabled;
  }

  // ==================== การจัดการ Manual Tracking ====================
  
  /// เริ่มติดตามการนอนแบบ Manual (จากหน้า Sleep Tracker)
  /// - ใช้เมื่อผู้ใช้กดปุ่มเริ่มติดตามเอง
  Future<bool> startManualTracking() async {
    debugPrint('[SleepTrackerManager] 🌙 เริ่มติดตามแบบ Manual');
    return await _sleepApi.startTracking();
  }

  /// หยุดติดตามการนอนแบบ Manual
  Future<void> stopManualTracking() async {
    debugPrint('[SleepTrackerManager] ⏹️ หยุดติดตามแบบ Manual');
    await _sleepApi.stopTracking();
  }

  // ==================== ข้อมูลสถานะ ====================
  
  /// ดึงข้อมูลการติดตามปัจจุบัน
  Map<String, dynamic> getCurrentStatus() {
    return {
      'isInitialized': _isInitialized,
      'isAutoTrackingEnabled': _autoTracker.isAutoTrackingEnabled,
      'isCurrentlyTracking': _autoTracker.isCurrentlyTracking,
      'hasDetectedSleep': _autoTracker.hasDetectedSleep,
      'trackingStartTime': _autoTracker.trackingStartTime,
      'sleepDetectedTime': _autoTracker.sleepDetectedTime,
      'apiStatus': _sleepApi.status,
      'apiIsTracking': _sleepApi.isTracking,
    };
  }

  /// แสดงสถานะปัจจุบันใน Debug Console
  void printStatus() {
    final status = getCurrentStatus();
    debugPrint('[SleepTrackerManager] 📊 สถานะปัจจุบัน:');
    debugPrint('  - Initialized: ${status['isInitialized']}');
    debugPrint('  - Auto Tracking Enabled: ${status['isAutoTrackingEnabled']}');
    debugPrint('  - Currently Tracking: ${status['isCurrentlyTracking']}');
    debugPrint('  - Sleep Detected: ${status['hasDetectedSleep']}');
    debugPrint('  - Tracking Start: ${status['trackingStartTime']}');
    debugPrint('  - Sleep Detected Time: ${status['sleepDetectedTime']}');
    debugPrint('  - API Status: ${status['apiStatus']}');
    debugPrint('  - API Tracking: ${status['apiIsTracking']}');
  }

  // ==================== ปิด Manager ====================
  
  /// ปิด Sleep Tracker Manager
  /// - เรียกเมื่อปิดแอพ
  void dispose() {
    debugPrint('[SleepTrackerManager] 🛑 กำลังปิด Sleep Tracker Manager...');
    
    _autoTracker.dispose();
    _sleepApi.dispose();
    
    _isInitialized = false;
    debugPrint('[SleepTrackerManager] ✅ ปิด Manager แล้ว');
  }
}
