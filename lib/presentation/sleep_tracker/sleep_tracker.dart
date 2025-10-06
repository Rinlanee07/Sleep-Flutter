import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/app_background.dart';
import '../../widgets/custom_bottom_bar.dart';
import 'widgets/modern_sleep_chart_painter.dart';
import 'widgets/environment_chart_painter.dart';
import 'widgets/sleep_stat_card.dart';
import 'widgets/gradient_button.dart';
import 'services/sleep_api_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sleep Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0E21),
        primaryColor: const Color(0xFFFF6B35),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF6B35),
          secondary: Color(0xFFF7931E),
          surface: Color(0xFF1D1F33),
        ),
      ),
      home: const SleepTrackerPage(),
    );
  }
}

class SleepTrackerPage extends StatefulWidget {
  // กำหนดว่าจะโชว์ bottom bar หรือไม่ (ค่าเริ่มต้น false เพื่อไม่ชนกับ main)
  final bool showBottomBar;

  const SleepTrackerPage({super.key, this.showBottomBar = false});

  @override
  State<SleepTrackerPage> createState() => _SleepTrackerPageState();
}

class _SleepTrackerPageState extends State<SleepTrackerPage>
    with TickerProviderStateMixin {
  int _bottomIndex = 3; // ค่าเริ่มต้นให้ชี้ไปที่ Stats

  // ใช้ Sleep API Service แทนการจัดการเอง
  final SleepApiService _sleepApiService = SleepApiService();
  StreamSubscription<SleepTrackingData>? _trackingSubscription;

  String _status = 'กำลังเตรียมการ...';
  int? _currentConfidence;
  int? _currentMotion;
  int? _currentLight;
  DateTime? _lastUpdate;
  DateTime? _sleepStartTime;
  List<Map<String, dynamic>> _segments = [];
  List<Map<String, dynamic>> _classifyHistory = [];

  late AnimationController _pulseController;

  // Sleep quality calculation
  String get sleepQuality {
    if (_currentConfidence == null) return 'กำลังวิเคราะห์';
    if (_currentConfidence! >= 80) return 'หลับสนิท';
    if (_currentConfidence! >= 60) return 'หลับดี';
    if (_currentConfidence! >= 40) return 'หลับพอใช้';
    if (_currentConfidence! >= 20) return 'หลับไม่สนิท';
    return 'ตื่นหรือเกือบตื่น';
  }

  Color get sleepQualityColor {
    if (_currentConfidence == null) return Colors.grey;
    if (_currentConfidence! >= 80) return const Color(0xFF4CAF50);
    if (_currentConfidence! >= 60) return const Color(0xFF8BC34A);
    if (_currentConfidence! >= 40) return const Color(0xFFFFC107);
    if (_currentConfidence! >= 20) return const Color(0xFFFF9800);
    return const Color(0xFFFF5252);
  }

  String get activityLevel {
    if (_currentMotion == null) return '-';
    if (_currentMotion! >= 80) return 'เคลื่อนไหวมาก';
    if (_currentMotion! >= 60) return 'เคลื่อนไหวปานกลาง';
    if (_currentMotion! >= 30) return 'เคลื่อนไหวเล็กน้อย';
    return 'นิ่งสนิท';
  }

  String get environmentLight {
    if (_currentLight == null) return '-';
    if (_currentLight! >= 70) return 'สว่าง';
    if (_currentLight! >= 30) return 'สว่างพอสมควร';
    return 'มืด';
  }

  Duration get totalSleepDuration {
    if (_segments.isEmpty) return Duration.zero;
    int total = 0;
    for (final seg in _segments) {
      final start = (seg['startMillis'] as int?) ?? 0;
      final end = (seg['endMillis'] as int?) ?? 0;
      if (start > 0 && end > 0) {
        total += (end - start);
      }
    }
    return Duration(milliseconds: total);
  }

  String formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    if (hours > 0) {
      return '$hours ชม. $minutes นาที';
    }
    return '$minutes นาที';
  }

  void _start() async {
    // ใช้ Manual Tracking (ไม่ใช่ Auto Tracking)
    final success = await _sleepApiService.startTracking();
    if (!success) {
      setState(() {
        _status = 'ไม่สามารถเริ่มติดตามได้';
      });
    }
  }

  void _stop() async {
    // หยุด Manual Tracking
    await _sleepApiService.stopTracking();
  }

  void _subscribeToTracking() {
    // ดึงข้อมูลปัจจุบัน
    final currentData = _sleepApiService.getCurrentData();
    _updateFromTrackingData(currentData);

    // Subscribe to stream
    _trackingSubscription = _sleepApiService.dataStream.listen((data) {
      if (mounted) {
        _updateFromTrackingData(data);
      }
    });
  }

  void _updateFromTrackingData(SleepTrackingData data) {
    setState(() {
      _status = data.status;
      _currentConfidence = data.currentConfidence;
      _currentMotion = data.currentMotion;
      _currentLight = data.currentLight;
      _lastUpdate = data.lastUpdate;
      _sleepStartTime = data.sleepStartTime;
      _segments = data.sleepSegments;
      _classifyHistory = data.classificationHistory;
    });
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    // Subscribe to tracking service
    _subscribeToTracking();

    // หมายเหตุ: ไม่เริ่มติดตามอัตโนมัติที่นี่แล้ว
    // เพราะมี Auto Sleep Tracker Service ทำงานในพื้นหลัง
    // หน้านี้ใช้สำหรับ Manual Tracking เท่านั้น
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _trackingSubscription?.cancel();
    // ไม่ stop service เพราะหน้าอื่นอาจใช้อยู่
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTracking = _status == 'กำลังติดตามการนอน';
    // ใช้ AspectRatio แทนการกำหนดความสูงตายตัว
    // กราฟจะมีขนาดเต็มความกว้างและปรับความสูงตามอัตราส่วน

    return AppBackground(
      blurAmount: 20.0,
      child: Scaffold(
        backgroundColor: const Color.fromARGB(70, 255, 255, 255),
        extendBodyBehindAppBar: true,
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sleep Tracker',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _status,
                            style: TextStyle(fontSize: 14, color: Colors.white),
                          ),
                        ],
                      ),
                      if (isTracking)
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4CAF50),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color.fromARGB(
                                      255,
                                      53,
                                      135,
                                      56,
                                    ).withOpacity(_pulseController.value * 0.5),
                                    blurRadius: 20,
                                    spreadRadius: 5,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.nights_stay,
                                color: Color(0xFF4CAF50),
                                size: 32,
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Main Sleep Quality Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          sleepQualityColor.withOpacity(0.3),
                          sleepQualityColor.withOpacity(0.1),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: sleepQualityColor.withOpacity(0.5),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'คุณภาพการนอน',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          sleepQuality,
                          style: TextStyle(
                            color: sleepQualityColor,
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (_sleepStartTime != null)
                          Text(
                            'เริ่มติดตาม: ${_sleepStartTime!.hour.toString().padLeft(2, '0')}:${_sleepStartTime!.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 14,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Sleep Chart
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1D1F33),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFF6B35),
                                    Color(0xFFF7931E),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.show_chart,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'กราฟการนอน 8 ชม.ล่าสุด',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // ใช้ AspectRatio เพื่อให้กราฟเป็นสี่เหลี่ยมที่สวยงาม
                        AspectRatio(
                          aspectRatio: 1.5, // อัตราส่วน กว้าง:สูง = 1.5:1
                          child: CustomPaint(
                            painter: ModernSleepChartPainter(
                              history: _classifyHistory,
                              segments: _segments,
                              nowMillis: DateTime.now().millisecondsSinceEpoch,
                              windowMillis: const Duration(
                                hours: 8,
                              ).inMilliseconds,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Environment Chart
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1D1F33),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFF9800),
                                    Color(0xFFFFC107),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.wb_sunny,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'สภาพแวดล้อม (แสง)',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // ใช้ AspectRatio สำหรับกราฟสภาพแวดล้อมด้วย
                        AspectRatio(
                          aspectRatio: 1.8, // อัตราส่วนกว้างกว่าเล็กน้อย
                          child: CustomPaint(
                            painter: EnvironmentChartPainter(
                              history: _classifyHistory,
                              nowMillis: DateTime.now().millisecondsSinceEpoch,
                              windowMillis: const Duration(
                                hours: 8,
                              ).inMilliseconds,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Stats Grid
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.0,
                    children: [
                      SleepStatCard(
                        title: 'ระยะเวลาการนอน',
                        value: formatDuration(totalSleepDuration),
                        icon: Icons.access_time,
                        color: const Color(0xFF2196F3),
                      ),
                      SleepStatCard(
                        title: 'ระดับการเคลื่อนไหว',
                        value: activityLevel,
                        icon: Icons.directions_run,
                        color: const Color(0xFFFF9800),
                      ),
                      SleepStatCard(
                        title: 'สภาพแสง',
                        value: environmentLight,
                        icon: Icons.wb_sunny,
                        color: const Color(0xFFFFC107),
                      ),
                      SleepStatCard(
                        title: 'ช่วงการนอน',
                        value: '${_segments.length} ช่วง',
                        icon: Icons.schedule,
                        color: const Color(0xFF9C27B0),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Control Button
                  Center(
                    child: isTracking
                        ? GradientButton(
                            text: 'หยุดติดตาม',
                            onPressed: _stop,
                            icon: Icons.stop,
                          )
                        : GradientButton(
                            text: 'เริ่มติดตาม',
                            onPressed: _start,
                            icon: Icons.bedtime,
                          ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
        // เพิ่ม bottom bar แบบเดียวกับ main แต่เปิดใช้ได้ตาม flag
        bottomNavigationBar: widget.showBottomBar
            ? SafeArea(
                child: CustomBottomBar(
                  currentIndex: _bottomIndex,
                  onTap: (int index) {
                    // อัปเดตค่าเลือกในหน้าท้องถิ่นนี้เท่านั้น
                    // ถ้าใช้ภายใต้ main ไม่ควรเปิด showBottomBar เพื่อเลี่ยงซ้อนกัน
                    setState(() {
                      _bottomIndex = index;
                    });
                  },
                ),
              )
            : null,
      ),
    );
  }
}
