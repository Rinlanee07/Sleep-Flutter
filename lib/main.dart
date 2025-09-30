import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  const SleepTrackerPage({super.key});

  @override
  State<SleepTrackerPage> createState() => _SleepTrackerPageState();
}

class _SleepTrackerPageState extends State<SleepTrackerPage> with TickerProviderStateMixin {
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
  
  // Calculate actual sleep state from all factors
  int calculateSleepDepth(int confidence, int motion, int light) {
    // High motion or high light = likely awake
    if (motion > 60 || light > 70) {
      return math.min(confidence, 30); // Cap at "awake/light sleep"
    }
    
    // Low confidence with low motion and low light = probably awake but still
    if (confidence < 40 && motion < 30 && light < 30) {
      return 40; // Light sleep (person is still, dark, but not confident sleeping)
    }
    
    // High confidence with low motion and low light = deep sleep
    if (confidence > 70 && motion < 30 && light < 30) {
      return math.min(100, confidence + 20); // Boost for ideal conditions
    }
    
    // Otherwise use confidence as base
    return confidence;
  }

  String get sleepStateText {
    if (_currentConfidence == null || _currentMotion == null || _currentLight == null) {
      return 'กำลังวิเคราะห์';
    }
    
    final depth = calculateSleepDepth(_currentConfidence!, _currentMotion!, _currentLight!);
    
    if (depth >= 85) return 'หลับลึกมาก';
    if (depth >= 65) return 'หลับลึก';
    if (depth >= 45) return 'หลับตื้น';
    if (depth >= 25) return 'หลับเบาๆ';
    return 'ยังไม่นอน / กำลังจะตื่น';
  }

  Color get sleepStateColor {
    if (_currentConfidence == null || _currentMotion == null || _currentLight == null) {
      return Colors.grey;
    }
    
    final depth = calculateSleepDepth(_currentConfidence!, _currentMotion!, _currentLight!);
    
    if (depth >= 85) return const Color(0xFF1B5E20); // Dark green
    if (depth >= 65) return const Color(0xFF4CAF50); // Green
    if (depth >= 45) return const Color(0xFF8BC34A); // Light green
    if (depth >= 25) return const Color(0xFFFFC107); // Yellow
    return const Color(0xFFFF5252); // Red
  }

  String get environmentQuality {
    if (_currentLight == null) return '-';
    if (_currentLight! >= 70) return 'ไม่เหมาะสม - สว่างเกินไป';
    if (_currentLight! >= 40) return 'พอใช้ - สว่างพอสมควร';
    if (_currentLight! >= 20) return 'ดี - มืดพอดี';
    return 'ดีมาก - มืดสนิท';
  }

  Color get environmentColor {
    if (_currentLight == null) return Colors.grey;
    if (_currentLight! >= 70) return const Color(0xFFFF5252);
    if (_currentLight! >= 40) return const Color(0xFFFF9800);
    if (_currentLight! >= 20) return const Color(0xFF8BC34A);
    return const Color(0xFF4CAF50);
  }

  String get activityLevel {
    if (_currentMotion == null) return '-';
    if (_currentMotion! >= 80) return 'เคลื่อนไหวมาก';
    if (_currentMotion! >= 60) return 'เคลื่อนไหวปานกลาง';
    if (_currentMotion! >= 30) return 'เคลื่อนไหวเล็กน้อย';
    return 'นิ่งสนิท';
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
              _classifyHistory.insert(0, {
                't': ts,
                'c': _currentConfidence ?? 0,
                'm': _currentMotion ?? 0,
                'l': _currentLight ?? 0,
              });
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
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTracking = _status == 'กำลังติดตามการนอน';
    
    return Scaffold(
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
                              color: sleepStateColor.withOpacity(0.2),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: sleepStateColor.withOpacity(_pulseController.value * 0.5),
                                  blurRadius: 20,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.nights_stay,
                              color: sleepStateColor,
                              size: 32,
                            ),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 32),

                // Main Sleep State Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        sleepStateColor.withOpacity(0.3),
                        sleepStateColor.withOpacity(0.1),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: sleepStateColor.withOpacity(0.5),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'สถานะการนอน',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        sleepStateText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: sleepStateColor,
                          fontSize: 32,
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

                // Sleep Depth Chart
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
                                colors: [Color(0xFF4CAF50), Color(0xFF8BC34A)],
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.bedtime, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'ระดับการนอน (8 ชม.)',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 220,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: SleepDepthChartPainter(
                            history: _classifyHistory,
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
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 180,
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
                  childAspectRatio: 1.2,
                  children: [
                    _buildStatCard(
                      title: 'ระยะเวลา',
                      value: formatDuration(totalSleepDuration),
                      icon: Icons.access_time,
                      color: const Color(0xFF2196F3),
                    ),
                    _buildStatCard(
                      title: 'การเคลื่อนไหว',
                      value: activityLevel,
                      icon: Icons.directions_run,
                      color: const Color(0xFFFF9800),
                    ),
                    _buildStatCard(
                      title: 'สภาพแวดล้อม',
                      value: environmentQuality,
                      icon: Icons.lightbulb_outline,
                      color: environmentColor,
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
    );
  }
}

class SleepDepthChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> history;
  final int nowMillis;
  final int windowMillis;

  SleepDepthChartPainter({
    required this.history,
    required this.nowMillis,
    required this.windowMillis,
  });

  int _calculateSleepDepth(int confidence, int motion, int light) {
    if (motion > 60 || light > 70) {
      return math.min(confidence, 30);
    }
    if (confidence < 40 && motion < 30 && light < 30) {
      return 40;
    }
    if (confidence > 70 && motion < 30 && light < 30) {
      return math.min(100, confidence + 20);
    }
    return confidence;
  }

  Color _getColorForDepth(int depth) {
    if (depth >= 85) return const Color(0xFF1B5E20);
    if (depth >= 65) return const Color(0xFF4CAF50);
    if (depth >= 45) return const Color(0xFF8BC34A);
    if (depth >= 25) return const Color(0xFFFFC107);
    return const Color(0xFFFF5252);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final leftMargin = 100.0;
    final rightMargin = 10.0;
    final topMargin = 20.0;
    final bottomMargin = 40.0;
    final chartWidth = size.width - leftMargin - rightMargin;
    final chartHeight = size.height - topMargin - bottomMargin;

    // Background
    final bgPaint = Paint()..color = const Color(0xFF0A0E21);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Draw zones
    final zones = [
      {'start': 0.0, 'end': 0.25, 'color': const Color(0xFF1B5E20), 'label': 'หลับลึกมาก'},
      {'start': 0.25, 'end': 0.45, 'color': const Color(0xFF4CAF50), 'label': 'หลับลึก'},
      {'start': 0.45, 'end': 0.65, 'color': const Color(0xFF8BC34A), 'label': 'หลับตื้น'},
      {'start': 0.65, 'end': 0.85, 'color': const Color(0xFFFFC107), 'label': 'หลับเบา'},
      {'start': 0.85, 'end': 1.0, 'color': const Color(0xFFFF5252), 'label': 'ยังไม่นอน'},
    ];

    for (final zone in zones) {
      final y1 = topMargin + chartHeight * (zone['start'] as double);
      final y2 = topMargin + chartHeight * (zone['end'] as double);
      final zonePaint = Paint()..color = (zone['color'] as Color).withOpacity(0.08);
      canvas.drawRect(Rect.fromLTWH(leftMargin, y1, chartWidth, y2 - y1), zonePaint);

      // Label
      final tp = TextPainter(
        text: TextSpan(
          text: zone['label'] as String,
          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(5, (y1 + y2) / 2 - tp.height / 2));
    }

    // Grid lines
    final gridPaint = Paint()..color = Colors.white.withOpacity(0.1)..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = topMargin + chartHeight * (i / 4);
      canvas.drawLine(Offset(leftMargin, y), Offset(leftMargin + chartWidth, y), gridPaint);
    }

    // Prepare data
    final minT = nowMillis - windowMillis;
    final points = history.where((e) => (e['t'] as int) >= minT).toList();
    points.sort((a, b) => (a['t'] as int).compareTo(b['t'] as int));

    if (points.isEmpty) {
      final noDataText = TextPainter(
        text: TextSpan(
          text: 'กำลังรอข้อมูล...',
          style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 16),
        ),
        textDirection: TextDirection.ltr,
      );
      noDataText.layout();
      noDataText.paint(canvas, Offset(leftMargin + (chartWidth - noDataText.width) / 2, topMargin + (chartHeight - noDataText.height) / 2));
      return;
    }

    // Draw filled area
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      
      final depth1 = _calculateSleepDepth(p1['c'] as int, p1['m'] as int, p1['l'] as int);
      final depth2 = _calculateSleepDepth(p2['c'] as int, p2['m'] as int, p2['l'] as int);
      
      final x1 = leftMargin + _mapX(p1['t'] as int, nowMillis, windowMillis, chartWidth);
      final y1 = topMargin + _mapY(depth1.toDouble(), chartHeight);
      final x2 = leftMargin + _mapX(p2['t'] as int, nowMillis, windowMillis, chartWidth);
      final y2 = topMargin + _mapY(depth2.toDouble(), chartHeight);

      final avgDepth = ((depth1 + depth2) / 2).round();
      final color = _getColorForDepth(avgDepth);
      
      final fillPath = Path()
        ..moveTo(x1, topMargin + chartHeight)
        ..lineTo(x1, y1)
        ..lineTo(x2, y2)
        ..lineTo(x2, topMargin + chartHeight)
        ..close();

      final fillPaint = Paint()..color = color.withOpacity(0.3);
      canvas.drawPath(fillPath, fillPaint);
    }

    // Draw lines
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      
      final depth1 = _calculateSleepDepth(p1['c'] as int, p1['m'] as int, p1['l'] as int);
      final depth2 = _calculateSleepDepth(p2['c'] as int, p2['m'] as int, p2['l'] as int);
      
      final x1 = leftMargin + _mapX(p1['t'] as int, nowMillis, windowMillis, chartWidth);
      final y1 = topMargin + _mapY(depth1.toDouble(), chartHeight);
      final x2 = leftMargin + _mapX(p2['t'] as int, nowMillis, windowMillis, chartWidth);
      final y2 = topMargin + _mapY(depth2.toDouble(), chartHeight);

      final avgDepth = ((depth1 + depth2) / 2).round();
      final color = _getColorForDepth(avgDepth);

      final linePaint = Paint()
        ..color = color
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), linePaint);
    }

    // Time labels
    final timeStyle = TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10);
    for (int i = 0; i <= 4; i++) {
      final timeOffset = (windowMillis / 4)