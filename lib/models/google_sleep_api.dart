// sleep_api_display_page.dart
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SleepApiDisplayPage extends StatefulWidget {
  const SleepApiDisplayPage({super.key});

  @override
  State<SleepApiDisplayPage> createState() => _SleepApiDisplayPageState();
}

class _SleepApiDisplayPageState extends State<SleepApiDisplayPage> 
    with TickerProviderStateMixin {
  
  // Channel สำหรับเชื่อมต่อกับ Native Code
  static const MethodChannel _methodChannel = MethodChannel('sleep_api/methods');
  static const EventChannel _eventChannel = EventChannel('sleep_api/events');

  // ตัวแปรสำหรับเก็บข้อมูลจาก API
  StreamSubscription? _eventSubscription;
  String _status = 'กำลังเตรียมการ...';
  int? _currentConfidence;
  int? _currentMotion;
  int? _currentLight;
  DateTime? _lastUpdate;
  DateTime? _sleepStartTime;
  final List<Map<String, dynamic>> _sleepSegments = [];
  final List<Map<String, dynamic>> _classificationHistory = [];

  late AnimationController _pulseController;

  // 📊 เมธอดคำนวณคุณภาพการนอนจากค่า Confidence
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

  // 📊 เมธอดคำนวณระดับการเคลื่อนไหว
  String get activityLevel {
    if (_currentMotion == null) return '-';
    if (_currentMotion! >= 80) return 'เคลื่อนไหวมาก';
    if (_currentMotion! >= 60) return 'เคลื่อนไหวปานกลาง';
    if (_currentMotion! >= 30) return 'เคลื่อนไหวเล็กน้อย';
    return 'นิ่งสนิท';
  }

  // 📊 เมธอดคำนวณสภาพแวดล้อมแสง
  String get environmentLight {
    if (_currentLight == null) return '-';
    if (_currentLight! >= 70) return 'สว่าง';
    if (_currentLight! >= 30) return 'สว่างพอสมควร';
    return 'มืด';
  }

  // 📊 เมธอดคำนวณระยะเวลาการนอนรวม
  Duration get totalSleepDuration {
    if (_sleepSegments.isEmpty) return Duration.zero;
    int totalMilliseconds = 0;
    for (final segment in _sleepSegments) {
      final start = (segment['startMillis'] as int?) ?? 0;
      final end = (segment['endMillis'] as int?) ?? 0;
      if (start > 0 && end > 0) {
        totalMilliseconds += (end - start);
      }
    }
    return Duration(milliseconds: totalMilliseconds);
  }

  // 📊 เมธอดจัดรูปแบบเวลา
  String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) {
      return '$hours ชม. $minutes นาที';
    }
    return '$minutes นาที';
  }

  // 🔐 เมธอดขออนุญาตใช้งานเซนเซอร์
  Future<void> _requestPermissions() async {
    final hasPermission = await _methodChannel.invokeMethod<bool>('checkPermission');
    if (hasPermission != true) {
      await _methodChannel.invokeMethod('requestPermission');
    }
  }

  // ▶️ เมธอดเริ่มการติดตามการนอน
  Future<void> startSleepTracking() async {
    setState(() => _status = 'กำลังขออนุญาต...');
    await _requestPermissions();
    
    setState(() => _status = 'กำลังเริ่มติดตาม...');
    await _methodChannel.invokeMethod('startSleepTracking');
    _sleepStartTime = DateTime.now();
    
    // เริ่มฟังข้อมูลจาก Event Channel
    _eventSubscription ??= _eventChannel.receiveBroadcastStream().listen(_handleEventData);
  }

  // ⏹️ เมธอดหยุดการติดตามการนอน
  Future<void> stopSleepTracking() async {
    await _methodChannel.invokeMethod('stopSleepTracking');
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    
    setState(() {
      _status = 'หยุดการติดตาม';
      _sleepStartTime = null;
    });
  }

  // 📨 เมธอดจัดการข้อมูลที่ได้รับจาก Event Channel
  void _handleEventData(dynamic event) {
    if (!mounted) return;

    setState(() {
      _status = 'กำลังติดตามการนอน';
      
      if (event is Map) {
        final eventData = Map<String, dynamic>.from(event);
        final type = eventData['type'] as String?;
        
        if (type == 'classify') {
          _handleClassificationData(eventData);
        } else if (type == 'segment') {
          _handleSegmentData(eventData);
        }
      }
    });
  }

  // 📊 จัดการข้อมูล Classification
  void _handleClassificationData(Map<String, dynamic> data) {
    _currentConfidence = data['confidence'] as int?;
    _currentMotion = data['motion'] as int?;
    _currentLight = data['light'] as int?;
    
    final timestamp = data['timestampMillis'] as int?;
    if (timestamp != null) {
      _lastUpdate = DateTime.fromMillisecondsSinceEpoch(timestamp);
      
      // บันทึกประวัติ classification
      _classificationHistory.insert(0, {
        'timestamp': timestamp,
        'confidence': _currentConfidence ?? 0,
        'motion': _currentMotion ?? 0,
        'light': _currentLight ?? 0,
      });
      
      // ล้างข้อมูลเก่าที่เกิน 8 ชั่วโมง
      final cutoffTime = DateTime.now().millisecondsSinceEpoch - 
          const Duration(hours: 8).inMilliseconds;
      _classificationHistory.removeWhere((entry) => 
          (entry['timestamp'] as int) < cutoffTime);
          
      // จำกัดจำนวนข้อมูลไม่ให้เกิน 1000 records
      if (_classificationHistory.length > 1000) {
        _classificationHistory.removeRange(1000, _classificationHistory.length);
      }
    }
  }

  // 📈 จัดการข้อมูล Segment
  void _handleSegmentData(Map<String, dynamic> data) {
    _sleepSegments.insert(0, data);
    if (_sleepSegments.length > 20) {
      _sleepSegments.removeLast();
    }
  }

  // 🎯 เมธอดสำหรับดึงข้อมูลปัจจุบัน (ให้หน้าอื่นๆ เรียกใช้)
  Map<String, dynamic> getCurrentSleepData() {
    return {
      'status': _status,
      'confidence': _currentConfidence,
      'motion': _currentMotion,
      'light': _currentLight,
      'sleepQuality': sleepQuality,
      'activityLevel': activityLevel,
      'environmentLight': environmentLight,
      'totalSleepDuration': totalSleepDuration,
      'sleepSegments': List<Map<String, dynamic>>.from(_sleepSegments),
      'classificationHistory': List<Map<String, dynamic>>.from(_classificationHistory),
      'lastUpdate': _lastUpdate,
      'sleepStartTime': _sleepStartTime,
    };
  }

  // 🎯 เมธอดสำหรับดึงข้อมูลสถิติ (ให้หน้าอื่นๆ เรียกใช้)
  Map<String, dynamic> getSleepStatistics() {
    return {
      'totalSleepTime': formatDuration(totalSleepDuration),
      'sleepQualityScore': _currentConfidence ?? 0,
      'sleepQualityText': sleepQuality,
      'segmentCount': _sleepSegments.length,
      'trackingStartTime': _sleepStartTime,
      'dataPointsCount': _classificationHistory.length,
    };
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    
    // เริ่มการติดตามทันทีเมื่อหน้าโหลด
    Future.microtask(startSleepTracking);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    stopSleepTracking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTracking = _status == 'กำลังติดตามการนอน';
    
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _buildHeader(isTracking),
            
            // Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Sleep Quality Card
                    _buildSleepQualityCard(),
                    const SizedBox(height: 20),
                    
                    // Charts Section
                    _buildChartsSection(),
                    const SizedBox(height: 20),
                    
                    // Statistics Grid
                    _buildStatisticsGrid(),
                    const SizedBox(height: 20),
                    
                    // Control Button
                    _buildControlButton(isTracking),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🏷️ Widget สร้าง Header
  Widget _buildHeader(bool isTracking) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFF6B35).withOpacity(0.8),
            const Color(0xFFF7931E).withOpacity(0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sleep API Data',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _status,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
          const Spacer(),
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
                        blurRadius: 15,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.nights_stay,
                    color: Color(0xFF4CAF50),
                    size: 28,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // 💤 Widget สร้าง Sleep Quality Card
  Widget _buildSleepQualityCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            sleepQualityColor.withOpacity(0.3),
            sleepQualityColor.withOpacity(0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: sleepQualityColor.withOpacity(0.5),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Text(
            'คุณภาพการนอนปัจจุบัน',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            sleepQuality,
            style: TextStyle(
              color: sleepQualityColor,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (_currentConfidence != null)
            Text(
              'ความมั่นใจ: $_currentConfidence%',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
          if (_sleepStartTime != null) ...[
            const SizedBox(height: 12),
            Text(
              'เริ่มติดตาม: ${_formatTime(_sleepStartTime!)}',
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 📈 Widget สร้างส่วนแสดงกราฟ
  Widget _buildChartsSection() {
    return Column(
      children: [
        // Sleep Chart
        _buildChartCard(
          title: 'กราฟการนอน 8 ชั่วโมงล่าสุด',
          icon: Icons.show_chart,
          gradientColors: const [Color(0xFFFF6B35), Color(0xFFF7931E)],
          child: SizedBox(
            height: 200,
            child: SleepQualityChart(
              history: _classificationHistory,
              segments: _sleepSegments,
            ),
          ),
        ),
        const SizedBox(height: 16),
        
        // Environment Chart
        _buildChartCard(
          title: 'สภาพแวดล้อม (แสงและการเคลื่อนไหว)',
          icon: Icons.wb_sunny,
          gradientColors: const [Color(0xFFFF9800), Color(0xFFFFC107)],
          child: SizedBox(
            height: 180,
            child: EnvironmentChart(
              history: _classificationHistory,
            ),
          ),
        ),
      ],
    );
  }

  // 🎴 Widget สร้างการ์ดสำหรับกราฟ
  Widget _buildChartCard({
    required String title,
    required IconData icon,
    required List<Color> gradientColors,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1F33),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: gradientColors),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  // 📊 Widget สร้างกริดสถิติ
  Widget _buildStatisticsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.2,
      children: [
        _buildStatItem(
          title: 'ระยะเวลาการนอน',
          value: formatDuration(totalSleepDuration),
          icon: Icons.access_time,
          color: const Color(0xFF2196F3),
        ),
        _buildStatItem(
          title: 'ระดับการเคลื่อนไหว',
          value: activityLevel,
          icon: Icons.directions_run,
          color: const Color(0xFFFF9800),
        ),
        _buildStatItem(
          title: 'สภาพแสง',
          value: environmentLight,
          icon: Icons.wb_sunny,
          color: const Color(0xFFFFC107),
        ),
        _buildStatItem(
          title: 'ช่วงการนอน',
          value: '${_sleepSegments.length} ช่วง',
          icon: Icons.schedule,
          color: const Color(0xFF9C27B0),
        ),
      ],
    );
  }

  // 📋 Widget สร้างรายการสถิติ
  Widget _buildStatItem({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1F33),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // 🎛️ Widget สร้างปุ่มควบคุม
  Widget _buildControlButton(bool isTracking) {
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
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isTracking ? stopSleepTracking : startSleepTracking,
          borderRadius: BorderRadius.circular(30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isTracking ? Icons.stop : Icons.play_arrow,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Text(
                  isTracking ? 'หยุดติดตาม' : 'เริ่มติดตาม',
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

  // ⏰ เมธอดจัดรูปแบบเวลา
  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

// 📈 Widget กราฟคุณภาพการนอน (ย่อจากโค้ดเดิม)
class SleepQualityChart extends StatelessWidget {
  final List<Map<String, dynamic>> history;
  final List<Map<String, dynamic>> segments;

  const SleepQualityChart({
    super.key,
    required this.history,
    required this.segments,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SleepChartPainter(
        history: history,
        segments: segments,
        nowMillis: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }
}

class _SleepChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> history;
  final List<Map<String, dynamic>> segments;
  final int nowMillis;

  _SleepChartPainter({
    required this.history,
    required this.segments,
    required this.nowMillis,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // วาดกราฟแบบง่ายๆ สำหรับตัวอย่าง
    final paint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    bool firstPoint = true;

    final windowMillis = const Duration(hours: 8).inMilliseconds;
    final minTime = nowMillis - windowMillis;

    final filteredHistory = history.where((e) => 
        (e['timestamp'] as int) >= minTime).toList()
      ..sort((a, b) => (a['timestamp'] as int).compareTo(b['timestamp'] as int));

    for (final point in filteredHistory) {
      final timestamp = point['timestamp'] as int;
      final confidence = point['confidence'] as int;
      
      final x = size.width * (timestamp - minTime) / windowMillis;
      final y = size.height * (100 - confidence) / 100;

      if (firstPoint) {
        path.moveTo(x, y);
        firstPoint = false;
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SleepChartPainter oldDelegate) {
    return oldDelegate.history != history || oldDelegate.nowMillis != nowMillis;
  }
}

// 🌡️ Widget กราฟสภาพแวดล้อม (ย่อจากโค้ดเดิม)
class EnvironmentChart extends StatelessWidget {
  final List<Map<String, dynamic>> history;

  const EnvironmentChart({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _EnvironmentChartPainter(
        history: history,
        nowMillis: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }
}

class _EnvironmentChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> history;
  final int nowMillis;

  _EnvironmentChartPainter({
    required this.history,
    required this.nowMillis,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // วาดกราฟแสงและการเคลื่อนไหวแบบง่ายๆ
    final lightPaint = Paint()
      ..color = const Color(0xFFFFC107)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final motionPaint = Paint()
      ..color = const Color(0xFFFF9800)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final windowMillis = const Duration(hours: 8).inMilliseconds;
    final minTime = nowMillis - windowMillis;

    final filteredHistory = history.where((e) => 
        (e['timestamp'] as int) >= minTime).toList()
      ..sort((a, b) => (a['timestamp'] as int).compareTo(b['timestamp'] as int));

    // วาดเส้นแสง
    final lightPath = Path();
    bool lightFirst = true;
    for (final point in filteredHistory) {
      final timestamp = point['timestamp'] as int;
      final light = point['light'] as int;
      
      final x = size.width * (timestamp - minTime) / windowMillis;
      final y = size.height * (100 - light) / 100;

      if (lightFirst) {
        lightPath.moveTo(x, y);
        lightFirst = false;
      } else {
        lightPath.lineTo(x, y);
      }
    }
    canvas.drawPath(lightPath, lightPaint);

    // วาดเส้นการเคลื่อนไหว
    final motionPath = Path();
    bool motionFirst = true;
    for (final point in filteredHistory) {
      final timestamp = point['timestamp'] as int;
      final motion = point['motion'] as int;
      
      final x = size.width * (timestamp - minTime) / windowMillis;
      final y = size.height * (100 - motion) / 100;

      if (motionFirst) {
        motionPath.moveTo(x, y);
        motionFirst = false;
      } else {
        motionPath.lineTo(x, y);
      }
    }
    canvas.drawPath(motionPath, motionPaint);
  }

  @override
  bool shouldRepaint(covariant _EnvironmentChartPainter oldDelegate) {
    return oldDelegate.history != history || oldDelegate.nowMillis != nowMillis;
  }
}