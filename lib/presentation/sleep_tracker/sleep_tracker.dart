import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../widgets/app_background.dart';
import '../../widgets/custom_bottom_bar.dart';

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

class _SleepTrackerPageState extends State<SleepTrackerPage> with TickerProviderStateMixin {
  int _bottomIndex = 3; // ค่าเริ่มต้นให้ชี้ไปที่ Stats
  static const _method = MethodChannel('sleep_api/methods');
  static const _events = EventChannel('sleep_api/events');

  StreamSubscription? _sub;
  String _status = 'กำลังเตรียมการ...';
  int? _currentConfidence;
  int? _currentMotion;
  int? _currentLight;
  DateTime? _lastUpdate;
  DateTime? _sleepStartTime;
  final List<Map<String, dynamic>> _segments = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> _classifyHistory = <Map<String, dynamic>>[];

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

  Future<void> _ensurePermission() async {
    final has = await _method.invokeMethod<bool>('checkPermission');
    if (has != true) {
      await _method.invokeMethod('requestPermission');
    }
  }

  void _start() async {
    setState(() => _status = 'กำลังขออนุญาต...');
    await _ensurePermission();
    setState(() => _status = 'กำลังเริ่มติดตาม...');
    await _method.invokeMethod('startSleepTracking');
    _sleepStartTime = DateTime.now();
    
    _sub ??= _events.receiveBroadcastStream().listen((event) {
      setState(() {
        _status = 'กำลังติดตามการนอน';
        if (event is Map) {
          final map = Map<String, dynamic>.from(event);
          final type = map['type'] as String?;
          if (type == 'classify') {
            _currentConfidence = map['confidence'] as int?;
            _currentMotion = map['motion'] as int?;
            _currentLight = map['light'] as int?;
            final ts = map['timestampMillis'] as int?;
            if (ts != null) {
              _lastUpdate = DateTime.fromMillisecondsSinceEpoch(ts);
              _classifyHistory.insert(0, {'t': ts, 'c': _currentConfidence ?? 0, 'm': _currentMotion ?? 0});
              final cutoff = DateTime.now().millisecondsSinceEpoch - const Duration(hours: 8).inMilliseconds;
              _classifyHistory.removeWhere((e) => (e['t'] as int) < cutoff);
              if (_classifyHistory.length > 1000) {
                _classifyHistory.removeRange(1000, _classifyHistory.length);
              }
            }
          } else if (type == 'segment') {
            _segments.insert(0, map);
            if (_segments.length > 20) _segments.removeLast();
          }
        }
      });
    }, onError: (e) {
      setState(() => _status = 'เกิดข้อผิดพลาด: $e');
    });
  }

  void _stop() async {
    await _method.invokeMethod('stopSleepTracking');
    await _sub?.cancel();
    _sub = null;
    setState(() {
      _status = 'หยุดการติดตาม';
      _sleepStartTime = null;
    });
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    Future.microtask(_start);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _stop();
    super.dispose();
  }

  Widget _buildGradientButton({
    required String text,
    required VoidCallback onPressed,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFF6B35), Color(0xFFF7931E), Color(0xFFFFC107)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF6B35).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white),
                const SizedBox(width: 12),
                Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      constraints: const BoxConstraints(minHeight: 140),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1F33),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container
          (
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTracking = _status == 'กำลังติดตามการนอน';
    final screenHeight = MediaQuery.of(context).size.height;
    final chartHeight = math.min(220.0, screenHeight * 0.28);
    final envChartHeight = math.min(180.0, screenHeight * 0.22);
    
    return AppBackground(
      blurAmount: 20.0,
      child: Scaffold(
        backgroundColor: Colors.transparent,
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
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.6),
                          ),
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
                              color: const Color(0xFF4CAF50).withOpacity(0.2),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF4CAF50).withOpacity(_pulseController.value * 0.5),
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
                                colors: [Color(0xFFFF6B35), Color(0xFFF7931E)],
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.show_chart, color: Colors.white, size: 20),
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
                      SizedBox(
                        height: chartHeight,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: ModernSleepChartPainter(
                            history: _classifyHistory,
                            segments: _segments,
                            nowMillis: DateTime.now().millisecondsSinceEpoch,
                            windowMillis: const Duration(hours: 8).inMilliseconds,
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
                                colors: [Color(0xFFFF9800), Color(0xFFFFC107)],
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.wb_sunny, color: Colors.white, size: 20),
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
                      SizedBox(
                        height: envChartHeight,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: EnvironmentChartPainter(
                            history: _classifyHistory,
                            nowMillis: DateTime.now().millisecondsSinceEpoch,
                            windowMillis: const Duration(hours: 8).inMilliseconds,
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
                    _buildStatCard(
                      title: 'ระยะเวลาการนอน',
                      value: formatDuration(totalSleepDuration),
                      icon: Icons.access_time,
                      color: const Color(0xFF2196F3),
                    ),
                    _buildStatCard(
                      title: 'ระดับการเคลื่อนไหว',
                      value: activityLevel,
                      icon: Icons.directions_run,
                      color: const Color(0xFFFF9800),
                    ),
                    _buildStatCard(
                      title: 'สภาพแสง',
                      value: environmentLight,
                      icon: Icons.wb_sunny,
                      color: const Color(0xFFFFC107),
                    ),
                    _buildStatCard(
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
                      ? _buildGradientButton(
                          text: 'หยุดติดตาม',
                          onPressed: _stop,
                          icon: Icons.stop,
                        )
                      : _buildGradientButton(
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

class ModernSleepChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> history;
  final List<Map<String, dynamic>> segments;
  final int nowMillis;
  final int windowMillis;

  ModernSleepChartPainter({
    required this.history,
    required this.segments,
    required this.nowMillis,
    required this.windowMillis,
  });

  Color _getColorForConfidence(int confidence) {
    // สีเขียว = นอนลึก, สีเหลือง = นอนตื้น, สีแดง = ตื่นหรือเกือบตื่น
    if (confidence >= 80) return const Color(0xFF4CAF50); // เขียว - นอนลึกมาก
    if (confidence >= 60) return const Color(0xFF8BC34A); // เขียวอ่อน - นอนลึก
    if (confidence >= 40) return const Color(0xFFFFC107); // เหลือง - นอนตื้น
    if (confidence >= 20) return const Color(0xFFFF9800); // ส้ม - นอนตื้นมาก
    return const Color(0xFFFF5252); // แดง - ตื่นหรือเกือบตื่น
  }

  String _getLabelForConfidence(int confidence) {
    if (confidence >= 80) return 'นอนลึกมาก';
    if (confidence >= 60) return 'นอนลึก';
    if (confidence >= 40) return 'นอนตื้น';
    if (confidence >= 20) return 'นอนตื้นมาก';
    return 'ตื่น/เกือบตื่น';
  }

  @override
  void paint(Canvas canvas, Size size) {
    final leftMargin = 80.0;
    final rightMargin = 10.0;
    final topMargin = 30.0;
    final bottomMargin = 40.0;
    final chartWidth = size.width - leftMargin - rightMargin;
    final chartHeight = size.height - topMargin - bottomMargin;

    // Background gradient
    final bgPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF1D1F33),
          const Color(0xFF0A0E21),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Draw colored zones (Deep sleep, Light sleep, Awake)
    final deepSleepZone = Paint()..color = const Color(0xFF4CAF50).withOpacity(0.08);
    final lightSleepZone = Paint()..color = const Color(0xFFFFC107).withOpacity(0.08);
    final awakeZone = Paint()..color = const Color(0xFFFF5252).withOpacity(0.08);

    canvas.drawRect(
      Rect.fromLTWH(leftMargin, topMargin, chartWidth, chartHeight * 0.2),
      deepSleepZone,
    );
    canvas.drawRect(
      Rect.fromLTWH(leftMargin, topMargin + chartHeight * 0.2, chartWidth, chartHeight * 0.4),
      lightSleepZone,
    );
    canvas.drawRect(
      Rect.fromLTWH(leftMargin, topMargin + chartHeight * 0.6, chartWidth, chartHeight * 0.4),
      awakeZone,
    );

    // Grid lines with labels
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..strokeWidth = 1;

    final textStyle = TextStyle(
      color: Colors.white.withOpacity(0.6),
      fontSize: 11,
      fontWeight: FontWeight.w500,
    );

    // Y-axis labels and lines
    final levels = [
      {'value': 100, 'label': 'ตื่น'},
      {'value': 80, 'label': 'นอนตื้น'},
      {'value': 60, 'label': ''},
      {'value': 40, 'label': ''},
      {'value': 20, 'label': 'นอนลึก'},
      {'value': 0, 'label': 'นอนลึกมาก'},
    ];

    for (final level in levels) {
      final value = level['value'] as int;
      final label = level['label'] as String;
      final y = topMargin + chartHeight * (1 - value / 100);
      
      canvas.drawLine(
        Offset(leftMargin, y),
        Offset(leftMargin + chartWidth, y),
        gridPaint,
      );

      if (label.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(text: label, style: textStyle),
          textDirection: TextDirection.ltr,
        );
        tp.layout();
        tp.paint(canvas, Offset(5, y - tp.height / 2));
      }
    }

    // Prepare data points
    final minT = nowMillis - windowMillis;
    final points = history.where((e) => (e['t'] as int) >= minT).toList();
    points.sort((a, b) => (a['t'] as int).compareTo(b['t'] as int));

    if (points.isEmpty) {
      // Show "waiting for data" message
      final noDataText = TextPainter(
        text: TextSpan(
          text: 'กำลังรอข้อมูล...',
          style: TextStyle(
            color: Colors.white.withOpacity(0.4),
            fontSize: 16,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      noDataText.layout();
      noDataText.paint(
        canvas,
        Offset(
          leftMargin + (chartWidth - noDataText.width) / 2,
          topMargin + (chartHeight - noDataText.height) / 2,
        ),
      );
      return;
    }

    // Draw colored area segments based on sleep depth
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      
      final t1 = p1['t'] as int;
      final c1 = (p1['c'] as int).clamp(0, 100);
      final t2 = p2['t'] as int;
      final c2 = (p2['c'] as int).clamp(0, 100);
      
      final x1 = leftMargin + _mapX(t1, nowMillis, windowMillis, chartWidth);
      final y1 = topMargin + _mapY(c1.toDouble(), chartHeight);
      final x2 = leftMargin + _mapX(t2, nowMillis, windowMillis, chartWidth);
      final y2 = topMargin + _mapY(c2.toDouble(), chartHeight);

      // Create gradient fill for this segment
      final avgConfidence = ((c1 + c2) / 2).round();
      final segmentColor = _getColorForConfidence(avgConfidence);
      
      final fillPath = Path()
        ..moveTo(x1, topMargin + chartHeight)
        ..lineTo(x1, y1)
        ..lineTo(x2, y2)
        ..lineTo(x2, topMargin + chartHeight)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            segmentColor.withOpacity(0.4),
            segmentColor.withOpacity(0.2),
            segmentColor.withOpacity(0.05),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(x1, topMargin, x2 - x1, chartHeight));
      
      canvas.drawPath(fillPath, fillPaint);
    }

    // Draw the main line with color changing based on sleep depth
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      
      final t1 = p1['t'] as int;
      final c1 = (p1['c'] as int).clamp(0, 100);
      final t2 = p2['t'] as int;
      final c2 = (p2['c'] as int).clamp(0, 100);
      
      final x1 = leftMargin + _mapX(t1, nowMillis, windowMillis, chartWidth);
      final y1 = topMargin + _mapY(c1.toDouble(), chartHeight);
      final x2 = leftMargin + _mapX(t2, nowMillis, windowMillis, chartWidth);
      final y2 = topMargin + _mapY(c2.toDouble(), chartHeight);

      final avgConfidence = ((c1 + c2) / 2).round();
      final lineColor = _getColorForConfidence(avgConfidence);

      // Glow effect
      final glowPaint = Paint()
        ..color = lineColor.withOpacity(0.4)
        ..strokeWidth = 8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), glowPaint);

      // Main line
      final linePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), linePaint);
    }

    // Draw data points with color coding
    for (int i = 0; i < points.length; i += math.max(1, points.length ~/ 30)) {
      final p = points[i];
      final t = p['t'] as int;
      final c = (p['c'] as int).clamp(0, 100);
      final x = leftMargin + _mapX(t, nowMillis, windowMillis, chartWidth);
      final y = topMargin + _mapY(c.toDouble(), chartHeight);
      
      final pointColor = _getColorForConfidence(c);
      
      final pointGlowPaint = Paint()
        ..color = pointColor.withOpacity(0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      
      final pointPaint = Paint()..color = pointColor;
      
      canvas.drawCircle(Offset(x, y), 8, pointGlowPaint);
      canvas.drawCircle(Offset(x, y), 4, pointPaint);
    }

    // Draw time labels on X-axis
    final timeStyle = TextStyle(
      color: Colors.white.withOpacity(0.5),
      fontSize: 10,
    );

    for (int i = 0; i <= 4; i++) {
      final timeOffset = (windowMillis / 4) * i;
      final timeMillis = nowMillis - windowMillis + timeOffset.toInt();
      final time = DateTime.fromMillisecondsSinceEpoch(timeMillis);
      final timeStr = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      
      final x = leftMargin + (chartWidth / 4) * i;
      
      final timeTp = TextPainter(
        text: TextSpan(text: timeStr, style: timeStyle),
        textDirection: TextDirection.ltr,
      );
      timeTp.layout();
      timeTp.paint(
        canvas,
        Offset(x - timeTp.width / 2, topMargin + chartHeight + 10),
      );

      // Vertical grid line
      final vGridPaint = Paint()
        ..color = Colors.white.withOpacity(0.1)
        ..strokeWidth = 1;
      canvas.drawLine(
        Offset(x, topMargin),
        Offset(x, topMargin + chartHeight),
        vGridPaint,
      );
    }
  }

  double _mapX(int t, int now, int window, double width) {
    final minT = now - window;
    final ratio = (t - minT) / window;
    return ratio * width;
  }

  double _mapY(double confidence, double height) {
    // Inverted: 100 confidence (awake) = top, 0 confidence (deep sleep) = bottom
    final ratio = confidence / 100.0;
    return ratio * height;
  }

  @override
  bool shouldRepaint(covariant ModernSleepChartPainter oldDelegate) {
    return oldDelegate.history != history ||
        oldDelegate.segments != segments ||
        oldDelegate.nowMillis != nowMillis;
  }
}

class EnvironmentChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> history; // expects keys: 't' (millis), 'l' (light 0-100), 'm' (motion 0-100)
  final int nowMillis;
  final int windowMillis;

  EnvironmentChartPainter({
    required this.history,
    required this.nowMillis,
    required this.windowMillis,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final left = 60.0;
    final right = 10.0;
    final top = 10.0;
    final bottom = 30.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;

    // Background
    final bg = Paint()..color = const Color(0xFF0A0E21);
    canvas.drawRect(Offset.zero & size, bg);

    // Grid
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = top + h * (i / 4);
      canvas.drawLine(Offset(left, y), Offset(left + w, y), gridPaint);
    }

    // High-light region shading (>=70)
    final yHighStart = top + h * (70 / 100);
    final highPaint = Paint()..color = const Color(0xFFFFC107).withOpacity(0.08);
    canvas.drawRect(Rect.fromLTWH(left, yHighStart, w, top + h - yHighStart), highPaint);

    // Prepare points
    final minT = nowMillis - windowMillis;
    final pts = history.where((e) => (e['t'] as int) >= minT).toList()
      ..sort((a, b) => (a['t'] as int).compareTo(b['t'] as int));

    // Light line
    final lightPaint = Paint()
      ..color = const Color(0xFFFFC107)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final lightPath = Path();
    bool lightFirst = true;
    for (final p in pts) {
      final t = p['t'] as int;
      final l = (p['l'] as int?) ?? 0;
      final x = left + _mapX(t, nowMillis, windowMillis, w);
      final y = top + _mapY(l.toDouble(), h);
      if (x < left) continue;
      if (lightFirst) {
        lightPath.moveTo(x, y);
        lightFirst = false;
      } else {
        lightPath.lineTo(x, y);
      }
    }
    if (!lightFirst) canvas.drawPath(lightPath, lightPaint);

    // Motion line
    final motionPaint = Paint()
      ..color = const Color(0xFFFF9800)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final motionPath = Path();
    bool motionFirst = true;
    for (final p in pts) {
      final t = p['t'] as int;
      final m = (p['m'] as int?) ?? 0;
      final x = left + _mapX(t, nowMillis, windowMillis, w);
      final y = top + _mapY(m.toDouble(), h);
      if (x < left) continue;
      if (motionFirst) {
        motionPath.moveTo(x, y);
        motionFirst = false;
      } else {
        motionPath.lineTo(x, y);
      }
    }
    if (!motionFirst) canvas.drawPath(motionPath, motionPaint);

    // Y-axis labels
    final labelStyle = TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 10);
    for (int i = 0; i <= 4; i++) {
      final val = (100 - i * 25).toString();
      final tp = TextPainter(
        text: TextSpan(text: val, style: labelStyle),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      final y = top + h * (i / 4);
      tp.paint(canvas, Offset(left - tp.width - 6, y - tp.height / 2));
    }

    // Time labels
    for (int i = 0; i <= 4; i++) {
      final t = nowMillis - windowMillis + ((windowMillis / 4) * i).toInt();
      final dt = DateTime.fromMillisecondsSinceEpoch(t);
      final label = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      final tp = TextPainter(
        text: TextSpan(text: label, style: labelStyle),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      final x = left + w * (i / 4);
      tp.paint(canvas, Offset(x - tp.width / 2, top + h + 6));
    }
  }

  double _mapX(int t, int now, int window, double width) {
    final minT = now - window;
    final ratio = (t - minT) / window;
    return ratio.clamp(0.0, 1.0) * width;
  }

  double _mapY(double v, double height) {
    final ratio = (v / 100.0).clamp(0.0, 1.0);
    return height * ratio;
  }

  @override
  bool shouldRepaint(covariant EnvironmentChartPainter oldDelegate) {
    return oldDelegate.history != history ||
        oldDelegate.nowMillis != nowMillis ||
        oldDelegate.windowMillis != windowMillis;
  }
}