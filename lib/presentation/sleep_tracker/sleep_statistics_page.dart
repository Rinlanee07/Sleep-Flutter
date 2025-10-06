// lib/presentation/sleep_tracker/sleep_statistics_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../../data/db_helper.dart';
import 'widgets/modern_sleep_chart_painter.dart';
import 'widgets/sleep_pie_chart_painter.dart';
import 'services/auto_sleep_tracker_service.dart';
import '../../widgets/app_background.dart';

/// หน้าสถิติการนอนหลับแบบรวม
/// แสดงกราฟการนอน 8 ชม.ล่าสุด และสถิติการนอนแบบปกติ
class SleepStatisticsPage extends StatefulWidget {
  const SleepStatisticsPage({Key? key}) : super(key: key);

  @override
  State<SleepStatisticsPage> createState() => _SleepStatisticsPageState();
}

class _SleepStatisticsPageState extends State<SleepStatisticsPage> {
  final DatabaseHelper _db = DatabaseHelper();
  final AutoSleepTrackerService _autoSleepTracker = AutoSleepTrackerService();

  bool _loading = true;
  List<Map<String, dynamic>> _sleepSessions = [];
  List<Map<String, dynamic>> _weeklyData = [];

  // ข้อมูลสำหรับกราฟ tracking (ดึงจาก Auto Sleep Tracker Service)
  List<Map<String, dynamic>> _trackingHistory = [];
  List<Map<String, dynamic>> _trackingSegments = [];
  bool _isTracking = false;
  bool _hasDetectedSleep = false; // เพิ่ม: ตรวจพบว่านอนจริงหรือยัง
  String _trackingStatus = '';

  // Stream subscription
  Timer? _updateTimer; // เปลี่ยนจาก StreamSubscription เป็น Timer

  // สถิติรวม
  double _avgSleepDuration = 0;
  double _avgSleepScore = 0; // คะแนนการนอนเฉลี่ย (0-100)
  double _totalSleepHours = 0; // ชั่วโมงรวม 30 วัน
  String _sleepQuality = '-';

  // ข้อมูลการนอนวันนี้
  Map<String, dynamic>? _todaySleepData;

  // สำหรับเปิดหน้าทดสอบ (กด AppBar 5 ครั้ง)
  int _debugTapCount = 0;
  Timer? _debugTapTimer;

  @override
  void initState() {
    super.initState();
    _loadData();
    _subscribeToSleepTracking();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    //ทดสอบ
    _debugTapTimer?.cancel();
    super.dispose();
  }

  /// ฟังก์ชันสำหรับเปิดหน้าทดสอบ (Developer Mode)
  void _onDebugTap() {
    _debugTapCount++;

    // รีเซ็ตตัวนับหลัง 2 วินาที
    _debugTapTimer?.cancel();
    _debugTapTimer = Timer(const Duration(seconds: 2), () {
      _debugTapCount = 0;
    });

    // ถ้ากด 5 ครั้ง เปิดหน้าทดสอบ
    if (_debugTapCount >= 5) {
      _debugTapCount = 0;
      _openTestPage();
    }
  }

  /// เปิดหน้าทดสอบ
  void _openTestPage() {
    // แสดง SnackBar แจ้งเตือน
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.science, color: Colors.white),
            const SizedBox(width: 12),
            const Text('เปิดหน้าทดสอบ Developer Mode'),
          ],
        ),
        backgroundColor: const Color(0xFF9C27B0),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    // Navigate to test page
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) {
          // Import the test page dynamically
          try {
            // สามารถใช้ dynamic import หรือสร้าง instance ของ test page
            return _buildTestPagePlaceholder();
          } catch (e) {
            return _buildTestPagePlaceholder();
          }
        },
      ),
    );
  }

  /// Placeholder สำหรับหน้าทดสอบ (ถ้า import ไม่ได้)
  Widget _buildTestPagePlaceholder() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🧪 Test Page'),
        backgroundColor: Colors.transparent,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.science, size: 64, color: Color(0xFF9C27B0)),
            const SizedBox(height: 20),
            const Text(
              'Test Page',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'ใช้งาน:\n'
                'import \'../../test/sleep_test_ui_page.dart\';\n'
                'แล้ว return SleepTestUIPage();',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Subscribe to Auto Sleep Tracker Service
  /// อัปเดตข้อมูลทุก 5 วินาที
  void _subscribeToSleepTracking() {
    // ดึงข้อมูลปัจจุบันก่อน
    _updateTrackingData();

    // ตั้ง Timer อัปเดตทุก 5 วินาที
    _updateTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        _updateTrackingData();
      }
    });
  }

  /// อัปเดตข้อมูลการติดตาม
  void _updateTrackingData() async {
    final currentData = _autoSleepTracker.getCurrentTrackingData();

    // ✅ แสดงกราฟทันที โดยไม่ต้องรอตรวจจับว่านอนจริง
    // ถ้ามีข้อมูลจาก AutoSleepTracker ให้ใช้เลย
    // ถ้าไม่มี ให้ดึงจาก database (สำหรับข้อมูลทดสอบ)
    List<Map<String, dynamic>> historyData = currentData.classificationHistory;
    List<Map<String, dynamic>> segmentsData = currentData.sleepSegments;

    // ถ้าไม่มีข้อมูลจาก AutoSleepTracker ให้ดึงจาก database
    if (historyData.isEmpty) {
      final dbData = await _loadSensorDataFromDatabase();
      historyData = dbData['history'] as List<Map<String, dynamic>>;
      segmentsData = dbData['segments'] as List<Map<String, dynamic>>;
    }

    setState(() {
      _trackingHistory = historyData;
      _trackingSegments = segmentsData;
      _isTracking = currentData.isTracking;
      _hasDetectedSleep = currentData.hasDetectedSleep;
      _trackingStatus = currentData.status;
    });
  }

  /// ดึงข้อมูล sensor จากฐานข้อมูล 8 ชั่วโมงล่าสุด
  Future<Map<String, dynamic>> _loadSensorDataFromDatabase() async {
    try {
      final database = await _db.database;
      final now = DateTime.now();
      final eightHoursAgo = now.subtract(const Duration(hours: 8));

      // ดึงข้อมูล sensor data 8 ชั่วโมงล่าสุด
      final sensorData = await database.query(
        'sleep_sensor_data',
        where: 'start_time >= ?',
        whereArgs: [eightHoursAgo.toIso8601String()],
        orderBy: 'start_time DESC',
      );

      // แปลงเป็นรูปแบบที่กราฟต้องการ
      List<Map<String, dynamic>> history = [];
      for (final data in sensorData) {
        final startTime = DateTime.tryParse(
          data['start_time'] as String? ?? '',
        );
        if (startTime != null) {
          final confidence =
              ((data['stage_confidence'] as double?) ?? 0.0) * 100;
          final movement = ((data['movement_level'] as double?) ?? 0.0) * 100;
          final light = ((data['light_level'] as double?) ?? 0.0) * 100;

          history.add({
            't': startTime.millisecondsSinceEpoch,
            'c': confidence.toInt(),
            'm': movement.toInt(),
            'l': light.toInt(),
          });
        }
      }

      return {
        'history': history,
        'segments': <Map<String, dynamic>>[], // segments จะดึงแยกถ้าต้องการ
      };
    } catch (e) {
      debugPrint('Error loading sensor data: $e');
      return {
        'history': <Map<String, dynamic>>[],
        'segments': <Map<String, dynamic>>[],
      };
    }
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);

    try {
      // โหลดข้อมูลการนอน 30 วันล่าสุด
      final sessions = await _db.getSleepSessions();
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      final recentSessions = sessions.where((s) {
        final startTime = DateTime.tryParse(s['start_time'] as String? ?? '');
        return startTime != null && startTime.isAfter(thirtyDaysAgo);
      }).toList();

      // คำนวณสถิติ
      if (recentSessions.isNotEmpty) {
        double totalDuration = 0;
        double totalSleepScore = 0;
        int scoreCount = 0;

        for (final session in recentSessions) {
          final duration = (session['duration'] as int?) ?? 0;
          totalDuration += duration;

          // ดึง sleep score จากตาราง sleep_sessions
          final sleepScore = (session['sleep_score'] as int?) ?? 0;
          if (sleepScore > 0) {
            totalSleepScore += sleepScore;
            scoreCount++;
          }
        }

        // คำนวณค่าเฉลี่ย
        _avgSleepDuration = totalDuration / recentSessions.length;
        _totalSleepHours = totalDuration / 60; // แปลงเป็นชั่วโมง
        _avgSleepScore = scoreCount > 0 ? totalSleepScore / scoreCount : 0;

        // ประเมินคุณภาพการนอนจาก sleep score (0-100)
        if (_avgSleepScore >= 90) {
          _sleepQuality = 'ยอดเยี่ยม';
        } else if (_avgSleepScore >= 75) {
          _sleepQuality = 'ดีมาก';
        } else if (_avgSleepScore >= 60) {
          _sleepQuality = 'ดี';
        } else if (_avgSleepScore >= 45) {
          _sleepQuality = 'พอใช้';
        } else if (_avgSleepScore >= 30) {
          _sleepQuality = 'ควรปรับปรุง';
        } else if (_avgSleepScore > 0) {
          _sleepQuality = 'ต้องปรับปรุงเร่งด่วน';
        } else {
          _sleepQuality = '-'; // ยังไม่มีข้อมูล
        }
      }

      // เตรียมข้อมูลรายสัปดาห์ (7 วันล่าสุด)
      final weeklyData = <Map<String, dynamic>>[];
      for (int i = 6; i >= 0; i--) {
        final date = now.subtract(Duration(days: i));
        final dateStr = DateFormat('yyyy-MM-dd').format(date);

        // หาข้อมูลการนอนของวันนั้น
        final daySession = recentSessions.where((s) {
          final startTime = DateTime.tryParse(s['start_time'] as String? ?? '');
          if (startTime == null) return false;
          final sessionDate = DateFormat('yyyy-MM-dd').format(startTime);
          return sessionDate == dateStr;
        }).toList();

        double totalDuration = 0;
        for (final session in daySession) {
          totalDuration += ((session['duration'] as int?) ?? 0) / 60.0;
        }

        weeklyData.add({
          'date': date,
          'duration': totalDuration,
          'dayName': DateFormat('EEE').format(date),
        });
      }

      // ดึงข้อมูลการนอนวันนี้
      await _loadTodaySleepData();

      setState(() {
        _sleepSessions = recentSessions;
        _weeklyData = weeklyData;
        _loading = false;
      });
    } catch (e) {
      print('Error loading sleep data: $e');
      setState(() => _loading = false);
    }
  }

  /// โหลดข้อมูลการนอนวันนี้
  Future<void> _loadTodaySleepData() async {
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final sessions = await _db.getSleepSessionsByDate(today);

      if (sessions.isEmpty) {
        _todaySleepData = null;
        return;
      }

      // เอา session ล่าสุดของวันนี้
      final session = sessions.first;
      final sessionId = session['id'] as int?;

      if (sessionId == null) {
        _todaySleepData = null;
        return;
      }

      // ดึงข้อมูล sensor data
      final database = await _db.database;
      final sensorData = await database.query(
        'sleep_sensor_data',
        where: 'sleep_session_id = ?',
        whereArgs: [sessionId],
      );

      // คำนวณสัดส่วนแต่ละ stage
      int deepMinutes = 0;
      int lightMinutes = 0;
      int remMinutes = 0;
      int awakeMinutes = 0;

      for (final data in sensorData) {
        final stage = data['sleep_stage'] as String? ?? '';
        final duration = data['duration'] as int? ?? 1;

        switch (stage) {
          case 'DEEP':
            deepMinutes += duration;
            break;
          case 'LIGHT':
            lightMinutes += duration;
            break;
          case 'REM':
            remMinutes += duration;
            break;
          case 'AWAKE':
            awakeMinutes += duration;
            break;
        }
      }

      final totalMinutes =
          deepMinutes + lightMinutes + remMinutes + awakeMinutes;

      _todaySleepData = {
        'deepMinutes': deepMinutes,
        'lightMinutes': lightMinutes,
        'remMinutes': remMinutes,
        'awakeMinutes': awakeMinutes,
        'totalMinutes': totalMinutes,
        'totalHours': totalMinutes / 60.0,
      };
    } catch (e) {
      print('Error loading today sleep data: $e');
      _todaySleepData = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        //ทดสอบ
        title: GestureDetector(
          onTap: _onDebugTap,
          child: const Text('สถิติการนอนหลับ'),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: AppBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: EdgeInsets.all(4.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. กราฟวงกลมการนอนวันนี้
                    _buildTodayPieChart(theme),
                    SizedBox(height: 3.h),

                    // 2. กราฟการนอน 8 ชม.ล่าสุด (กำลังติดตาม)
                    _buildTrackingChart(theme),
                    SizedBox(height: 3.h),

                    // 3. กราฟสถิติรายสัปดาห์
                    _buildWeeklyChart(theme),
                    SizedBox(height: 3.h),

                    // 4. สถิติรวม 30 วัน
                    _buildSummaryCards(theme),
                    SizedBox(height: 3.h),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildTodayPieChart(ThemeData theme) {
    if (_todaySleepData == null) {
      return Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(2.w),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF9C27B0), Color(0xFFE91E63)],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.pie_chart,
                    color: Colors.white,
                    size: 18.sp,
                  ),
                ),
                SizedBox(width: 3.w),
                Text(
                  'การนอนวันนี้',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            SizedBox(height: 3.h),
            Icon(
              Icons.bedtime_outlined,
              size: 48.sp,
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.3),
            ),
            SizedBox(height: 1.h),
            Text(
              'ยังไม่มีข้อมูลการนอนวันนี้',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
              ),
            ),
            SizedBox(height: 2.h),
          ],
        ),
      );
    }

    final deepMinutes = _todaySleepData!['deepMinutes'] as int;
    final lightMinutes = _todaySleepData!['lightMinutes'] as int;
    final remMinutes = _todaySleepData!['remMinutes'] as int;
    final awakeMinutes = _todaySleepData!['awakeMinutes'] as int;
    final totalHours = _todaySleepData!['totalHours'] as double;

    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(2.w),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF9C27B0), Color(0xFFE91E63)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.pie_chart, color: Colors.white, size: 18.sp),
              ),
              SizedBox(width: 3.w),
              Text(
                'การนอนวันนี้',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: 3.h),
          // กราฟวงกลม
          AspectRatio(
            aspectRatio: 1.0, // สี่เหลี่ยมจัตุรัส
            child: CustomPaint(
              painter: SleepPieChartPainter(
                deepMinutes: deepMinutes,
                lightMinutes: lightMinutes,
                remMinutes: remMinutes,
                awakeMinutes: awakeMinutes,
                totalHours: totalHours,
              ),
            ),
          ),
          SizedBox(height: 2.h),
          // Legend (คำอธิบายสี)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildLegendItem('นอนลึก', const Color(0xFF1976D2), deepMinutes),
              _buildLegendItem(
                'นอนตื้น',
                const Color(0xFF42A5F5),
                lightMinutes,
              ),
            ],
          ),
          SizedBox(height: 1.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildLegendItem('REM', const Color(0xFF9C27B0), remMinutes),
              _buildLegendItem('ตื่น', const Color(0xFFFF9800), awakeMinutes),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color, int minutes) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 1.w),
        Text(
          '$label: ${(minutes / 60).toStringAsFixed(1)}h',
          style: TextStyle(fontSize: 10.sp),
        ),
      ],
    );
  }

  Widget _buildSummaryCards(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'สรุปภาพรวม (30 วันล่าสุด)',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 2.h),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                theme: theme,
                title: 'เฉลี่ยต่อคืน',
                value: '${(_avgSleepDuration / 60).toStringAsFixed(1)} ชม.',
                icon: Icons.access_time,
                color: const Color(0xFF2196F3),
              ),
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: _buildStatCard(
                theme: theme,
                title: 'คะแนนเฉลี่ย',
                value: _avgSleepScore > 0
                    ? _avgSleepScore.toStringAsFixed(1)
                    : '-',
                icon: Icons.star,
                color: const Color(0xFFFFC107),
              ),
            ),
          ],
        ),
        SizedBox(height: 2.h),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                theme: theme,
                title: 'ชั่วโมงรวม',
                value: '${_totalSleepHours.toStringAsFixed(1)} ชม.',
                icon: Icons.schedule,
                color: const Color(0xFF9C27B0),
              ),
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: _buildStatCard(
                theme: theme,
                title: 'คุณภาพ',
                value: _sleepQuality,
                icon: Icons.favorite,
                color: const Color(0xFFE91E63),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required ThemeData theme,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20.sp),
          SizedBox(height: 1.h),
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
            ),
          ),
          SizedBox(height: 0.5.h),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingChart(ThemeData theme) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(2.w),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _isTracking
                        ? [const Color(0xFF4CAF50), const Color(0xFF8BC34A)]
                        : [const Color(0xFF9E9E9E), const Color(0xFFBDBDBD)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _isTracking ? Icons.show_chart : Icons.info_outline,
                  color: Colors.white,
                  size: 18.sp,
                ),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'กราฟการนอน 8 ชม.ล่าสุด',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _isTracking
                          ? (_hasDetectedSleep
                                ? 'กำลังบันทึก (${_trackingHistory.length} จุดข้อมูล)'
                                : 'กำลังตรวจจับการนอน...')
                          : _trackingStatus.isEmpty
                          ? 'ไม่ได้ติดตาม'
                          : _trackingStatus,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _isTracking
                            ? (_hasDetectedSleep
                                  ? const Color(0xFF4CAF50)
                                  : const Color(0xFFFFC107))
                            : theme.textTheme.bodySmall?.color?.withOpacity(
                                0.6,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          // กราฟการนอน - ใช้ AspectRatio เพื่อให้เป็นสี่เหลี่ยมที่สวยงาม
          AspectRatio(
            aspectRatio: 1.5, // อัตราส่วน กว้าง:สูง = 1.5:1 (เช่น 300:200)
            child: Container(
              width: double.infinity,
              child: _trackingHistory.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 40.sp,
                            color: theme.textTheme.bodySmall?.color
                                ?.withOpacity(0.3),
                          ),
                          SizedBox(height: 1.h),
                          Text(
                            'ไม่มีข้อมูลการติดตาม',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.textTheme.bodySmall?.color
                                  ?.withOpacity(0.5),
                            ),
                          ),
                          SizedBox(height: 0.5.h),
                          Text(
                            _isTracking && !_hasDetectedSleep
                                ? 'กำลังรอตรวจจับว่านอนจริง...'
                                : 'ระบบจะติดตามอัตโนมัติตามเวลาที่ตั้งไว้',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.textTheme.bodySmall?.color
                                  ?.withOpacity(0.4),
                            ),
                          ),
                        ],
                      ),
                    )
                  : CustomPaint(
                      painter: ModernSleepChartPainter(
                        history: _trackingHistory,
                        segments: _trackingSegments,
                        nowMillis: DateTime.now().millisecondsSinceEpoch,
                        windowMillis: const Duration(hours: 8).inMilliseconds,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(ThemeData theme) {
    if (_weeklyData.isEmpty) {
      return const SizedBox.shrink();
    }

    final maxDuration = _weeklyData
        .map((d) => d['duration'] as double)
        .reduce((a, b) => a > b ? a : b);

    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(2.w),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2196F3), Color(0xFF03A9F4)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.bar_chart, color: Colors.white, size: 18.sp),
              ),
              SizedBox(width: 3.w),
              Text(
                'สถิติรายสัปดาห์',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: _weeklyData.map((data) {
                final duration = data['duration'] as double;
                final dayName = data['dayName'] as String;
                final heightPercent = maxDuration > 0
                    ? (duration / maxDuration)
                    : 0;

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 1.w),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (duration > 0)
                          Text(
                            '${duration.toStringAsFixed(1)}h',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 8.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        SizedBox(height: 0.5.h),
                        Container(
                          height: (140 * heightPercent).toDouble(),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: duration >= 7
                                  ? [
                                      const Color(0xFF4CAF50),
                                      const Color(0xFF8BC34A),
                                    ]
                                  : duration >= 6
                                  ? [
                                      const Color(0xFF2196F3),
                                      const Color(0xFF03A9F4),
                                    ]
                                  : [
                                      const Color(0xFFFF9800),
                                      const Color(0xFFFFC107),
                                    ],
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        SizedBox(height: 1.h),
                        Text(
                          dayName,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 9.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSessions(ThemeData theme) {
    if (_sleepSessions.isEmpty) {
      return const SizedBox.shrink();
    }

    final recentSessions = _sleepSessions.take(10).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'การนอนล่าสุด',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 2.h),
        ...recentSessions.map((session) {
          final startTime = DateTime.tryParse(
            session['start_time'] as String? ?? '',
          );
          final duration = (session['duration'] as int?) ?? 0;
          final score = (session['sleep_score'] as int?) ?? 0;
          final qualityInt = (session['sleep_quality'] as int?) ?? 0;
          final quality = _getQualityText(qualityInt);

          return Container(
            margin: EdgeInsets.only(bottom: 2.h),
            padding: EdgeInsets.all(3.w),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(2.w),
                  decoration: BoxDecoration(
                    color: _getScoreColor(score).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.nights_stay,
                    color: _getScoreColor(score),
                    size: 20.sp,
                  ),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        startTime != null
                            ? DateFormat('dd MMM yyyy, HH:mm').format(startTime)
                            : '-',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 0.5.h),
                      Text(
                        '$quality • ${(duration / 60).toStringAsFixed(1)} ชม.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withOpacity(
                            0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                  decoration: BoxDecoration(
                    color: _getScoreColor(score).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$score',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _getScoreColor(score),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return const Color(0xFF4CAF50);
    if (score >= 60) return const Color(0xFF2196F3);
    if (score >= 40) return const Color(0xFFFFC107);
    return const Color(0xFFFF5252);
  }

  String _getQualityText(int quality) {
    switch (quality) {
      case 5:
        return 'ดีมาก';
      case 4:
        return 'ดี';
      case 3:
        return 'ปานกลาง';
      case 2:
        return 'พอใช้';
      case 1:
        return 'ควรปรับปรุง';
      default:
        return '-';
    }
  }
}
