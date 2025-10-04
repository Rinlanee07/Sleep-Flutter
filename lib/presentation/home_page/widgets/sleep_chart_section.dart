import 'package:flutter/material.dart';
import 'dart:math';

class SleepChartSection extends StatefulWidget {
  final Color peachColor;

  const SleepChartSection({super.key, required this.peachColor});

  @override
  State<SleepChartSection> createState() => _SleepChartSectionState();
}

class _SleepChartSectionState extends State<SleepChartSection> {
  // ข้อมูลตัวอย่างการนอน 7 วัน
  final List<SleepData> _sleepData = [
    SleepData(day: 'Mon', hours: 7.5, quality: 85),
    SleepData(day: 'Tue', hours: 6.8, quality: 78),
    SleepData(day: 'Wed', hours: 8.2, quality: 92),
    SleepData(day: 'Thu', hours: 7.0, quality: 80),
    SleepData(day: 'Fri', hours: 6.5, quality: 75),
    SleepData(day: 'Sat', hours: 9.0, quality: 95),
    SleepData(day: 'Sun', hours: 8.5, quality: 88),
  ];

  @override
  Widget build(BuildContext context) {
    // คำนวณค่าเฉลี่ย
    final averageHours = _sleepData.map((e) => e.hours).reduce((a, b) => a + b) / _sleepData.length;
    final averageQuality = _sleepData.map((e) => e.quality).reduce((a, b) => a + b) / _sleepData.length;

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
                'Sleep Overview',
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
                  '7 Days',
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
                  title: 'Avg Sleep',
                  value: '${averageHours.toStringAsFixed(1)}h',
                  icon: Icons.bedtime,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'Avg Quality',
                  value: '${averageQuality.toStringAsFixed(0)}%',
                  icon: Icons.star,
                  color: Colors.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // กราฟแท่ง
          const Text(
            'Sleep Hours Trend',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 140,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _sleepData.map((data) => _BarChartItem(
                data: data,
                maxHours: _sleepData.map((e) => e.hours).reduce((a, b) => a > b ? a : b),
              )).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // กราฟวงกลมแสดงคุณภาพการนอน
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
                      progress: averageQuality / 100,
                      backgroundColor: Colors.white12,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${averageQuality.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Text(
                        'Quality',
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
