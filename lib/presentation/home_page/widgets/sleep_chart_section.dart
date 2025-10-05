import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import '../../../data/db_helper.dart';

class SleepChartSection extends StatefulWidget {
  final Color peachColor;

  const SleepChartSection({super.key, required this.peachColor});

  @override
  State<SleepChartSection> createState() => _SleepChartSectionState();
}

class _SleepChartSectionState extends State<SleepChartSection> {
  final DatabaseHelper _db = DatabaseHelper();
  
  bool _loading = true;
  List<SleepData> _weeklyData = [];
  double _avg7Days = 0;
  double _avg30Days = 0;
  double _avgQuality7Days = 0;
  double _avgQuality30Days = 0;
  int _totalSessions = 0;
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  Future<void> _loadData() async {
    setState(() => _loading = true);
    
    try {
      final sessions = await _db.getSleepSessions();
      final now = DateTime.now();
      
      // ข้อมูล 30 วันล่าสุด
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));
      final sessions30Days = sessions.where((s) {
        final startTime = DateTime.tryParse(s['start_time'] as String? ?? '');
        return startTime != null && startTime.isAfter(thirtyDaysAgo);
      }).toList();
      
      // ข้อมูล 7 วันล่าสุด
      final sevenDaysAgo = now.subtract(const Duration(days: 7));
      final sessions7Days = sessions.where((s) {
        final startTime = DateTime.tryParse(s['start_time'] as String? ?? '');
        return startTime != null && startTime.isAfter(sevenDaysAgo);
      }).toList();
      
      // คำนวณค่าเฉลี่ย 30 วัน
      if (sessions30Days.isNotEmpty) {
        double totalDuration = 0;
        double totalScore = 0;
        for (final session in sessions30Days) {
          totalDuration += ((session['total_duration_min'] as int?) ?? 0) / 60.0;
          totalScore += (session['sleep_score'] as int?) ?? 0;
        }
        _avg30Days = totalDuration / sessions30Days.length;
        _avgQuality30Days = totalScore / sessions30Days.length;
        _totalSessions = sessions30Days.length;
      }
      
      // คำนวณค่าเฉลี่ย 7 วัน
      if (sessions7Days.isNotEmpty) {
        double totalDuration = 0;
        double totalScore = 0;
        for (final session in sessions7Days) {
          totalDuration += ((session['total_duration_min'] as int?) ?? 0) / 60.0;
          totalScore += (session['sleep_score'] as int?) ?? 0;
        }
        _avg7Days = totalDuration / sessions7Days.length;
        _avgQuality7Days = totalScore / sessions7Days.length;
      }
      
      // เตรียมข้อมูลรายวัน (7 วันล่าสุด)
      final weeklyData = <SleepData>[];
      for (int i = 6; i >= 0; i--) {
        final date = now.subtract(Duration(days: i));
        final dateStr = DateFormat('yyyy-MM-dd').format(date);
        final dayName = DateFormat('EEE').format(date);
        
        final daySession = sessions.where((s) {
          final startTime = DateTime.tryParse(s['start_time'] as String? ?? '');
          if (startTime == null) return false;
          final sessionDate = DateFormat('yyyy-MM-dd').format(startTime);
          return sessionDate == dateStr;
        }).toList();
        
        double totalDuration = 0;
        double totalQuality = 0;
        for (final session in daySession) {
          totalDuration += ((session['total_duration_min'] as int?) ?? 0) / 60.0;
          totalQuality += (session['sleep_score'] as int?) ?? 0;
        }
        
        if (daySession.isNotEmpty) {
          totalQuality = totalQuality / daySession.length;
        }
        
        weeklyData.add(SleepData(
          day: dayName,
          hours: totalDuration,
          quality: totalQuality,
        ));
      }
      
      setState(() {
        _weeklyData = weeklyData;
        _loading = false;
      });
    } catch (e) {
      print('Error loading sleep data: $e');
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.peachColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // หัวข้อ
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ภาพรวมการนอน',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: widget.peachColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  '$_totalSessions ครั้ง (30 วัน)',
                  style: TextStyle(
                    fontSize: 12,
                    color: widget.peachColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // สถิติรวม
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'เฉลี่ย 7 วัน',
                  value: '${_avg7Days.toStringAsFixed(1)}h',
                  icon: Icons.bedtime,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  title: 'เฉลี่ย 30 วัน',
                  value: '${_avg30Days.toStringAsFixed(1)}h',
                  icon: Icons.calendar_month,
                  color: Colors.purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'คะแนน 7 วัน',
                  value: '${_avgQuality7Days.toStringAsFixed(0)}',
                  icon: Icons.star,
                  color: Colors.amber,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  title: 'คะแนน 30 วัน',
                  value: '${_avgQuality30Days.toStringAsFixed(0)}',
                  icon: Icons.grade,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // กราฟแท่ง
          const Text(
            'แนวโน้ม 7 วันล่าสุด',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
          _weeklyData.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'ไม่มีข้อมูลการนอน',
                      style: TextStyle(color: Colors.white54),
                    ),
                  ),
                )
              : SizedBox(
                  height: 140,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: _weeklyData.map((data) => _BarChartItem(
                      data: data,
                      maxHours: _weeklyData.map((e) => e.hours).reduce((a, b) => a > b ? a : b),
                    )).toList(),
                  ),
                ),
          const SizedBox(height: 12),

          // กราฟวงกลมแสดงคุณภาพการนอน
          if (_avgQuality7Days > 0)
            Center(
              child: SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(140, 140),
                      painter: _CircularProgressPainter(
                        progress: _avgQuality7Days / 100,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_avgQuality7Days.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Text(
                          'คะแนนเฉลี่ย',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

}

class SleepData {
  final String day;
  final double hours;
  final double quality;

  SleepData({
    required this.day,
    required this.hours,
    required this.quality,
  });
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 20,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(
              fontSize: 10,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarChartItem extends StatelessWidget {
  final SleepData data;
  final double maxHours;

  const _BarChartItem({
    required this.data,
    required this.maxHours,
  });

  @override
  Widget build(BuildContext context) {
    final height = (data.hours / maxHours) * 100;
    final color = _getBarColor(data.hours);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 20,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          data.day,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${data.hours.toStringAsFixed(1)}h',
          style: const TextStyle(
            fontSize: 9,
            color: Colors.white60,
          ),
        ),
      ],
    );
  }

  Color _getBarColor(double hours) {
    if (hours >= 8) return Colors.green;
    if (hours >= 7) return Colors.lightGreen;
    if (hours >= 6) return Colors.yellow;
    return Colors.orange;
  }
}

class _CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color backgroundColor;

  _CircularProgressPainter({
    required this.progress,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    // วาดพื้นหลังวงกลม
    final backgroundPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    canvas.drawCircle(center, radius, backgroundPaint);

    // วาดส่วนของความคืบหน้าด้วยสีไล่เฉดเหมือน setalarm_page
    final progressPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.deepPurpleAccent,
          Colors.purpleAccent,
          Colors.pinkAccent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 12;

    // วาดส่วนของความคืบหน้า
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2, // เริ่มจากด้านบน
      progress * 2 * pi, // ความคืบหน้า
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.backgroundColor != backgroundColor;
  }
}
