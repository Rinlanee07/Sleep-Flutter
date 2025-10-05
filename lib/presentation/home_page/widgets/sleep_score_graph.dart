import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../data/db_helper.dart';

class SleepScoreGraph extends StatefulWidget {
  final Color backgroundColor;

  const SleepScoreGraph({
    super.key,
    required this.backgroundColor,
  });

  @override
  State<SleepScoreGraph> createState() => _SleepScoreGraphState();
}

class _SleepScoreGraphState extends State<SleepScoreGraph>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  int? _latestSleepScore;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _loadLatestSleepScore();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadLatestSleepScore() async {
    try {
      final dbHelper = DatabaseHelper();
      final sessions = await dbHelper.getSleepSessions();
      
      if (sessions.isNotEmpty && sessions.first['sleep_score'] != null) {
        setState(() {
          _latestSleepScore = sessions.first['sleep_score'] as int;
          _isLoading = false;
        });
        _animationController.forward();
      } else {
        setState(() {
          _latestSleepScore = null;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading sleep score: $e');
      setState(() {
        _latestSleepScore = null;
        _isLoading = false;
      });
    }
  }

  String _getSleepQualityText(int score) {
    if (score >= 85) return 'ยอดเยี่ยม';
    if (score >= 70) return 'ดีมาก';
    if (score >= 60) return 'ดี';
    if (score >= 50) return 'พอใช้';
    return 'ควรปรับปรุง';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: widget.backgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
      child: Column(
        children: [
          const Text(
            'คะแนนการนอนล่าสุด',
            style: TextStyle(
              fontSize: 22,
              color: Colors.white,
              fontFamily: 'Caveat',
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 30),
          _isLoading
              ? const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                )
              : _latestSleepScore == null
                  ? Column(
                      children: [
                        Icon(
                          Icons.bedtime_outlined,
                          size: 80,
                          color: Colors.white.withOpacity(0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'ยังไม่มีข้อมูลการนอน',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white.withOpacity(0.6),
                            fontFamily: 'ComicSansMS',
                          ),
                        ),
                      ],
                    )
                  : AnimatedBuilder(
                      animation: _animation,
                      builder: (context, child) {
                        return CustomPaint(
                          size: const Size(200, 200),
                          painter: CircularSleepScorePainter(
                            score: _latestSleepScore!,
                            progress: _animation.value,
                          ),
                          child: SizedBox(
                            width: 200,
                            height: 200,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '${(_latestSleepScore! * _animation.value).toInt()}',
                                    style: const TextStyle(
                                      fontSize: 56,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      fontFamily: 'ComicSansMS',
                                    ),
                                  ),
                                  Text(
                                    _getSleepQualityText(_latestSleepScore!),
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.white.withOpacity(0.8),
                                      fontFamily: 'ComicSansMS',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ],
      ),
    );
  }
}

class CircularSleepScorePainter extends CustomPainter {
  final int score;
  final double progress;

  CircularSleepScorePainter({
    required this.score,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 15;

    // Background circle
    final backgroundPaint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, backgroundPaint);

    // Gradient progress circle
    final rect = Rect.fromCircle(center: center, radius: radius);
    
    // Create gradient from purple to pink
    final gradient = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: -math.pi / 2 + 2 * math.pi * (score / 100) * progress,
      colors: const [
        Color(0xFF9C27B0), // Purple
        Color(0xFFBA68C8), // Light purple
        Color(0xFFE91E63), // Pink
        Color(0xFFF06292), // Light pink
      ],
      tileMode: TileMode.clamp,
    );

    final progressPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;

    // Draw arc
    final sweepAngle = 2 * math.pi * (score / 100) * progress;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );

    // Draw glow effect
    if (progress > 0.8) {
      final glowPaint = Paint()
        ..color = const Color(0xFFE91E63).withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 25
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweepAngle,
        false,
        glowPaint,
      );
    }

    // Draw dots at start and end of arc
    if (progress > 0.1) {
      final startDotPaint = Paint()
        ..color = const Color(0xFF9C27B0)
        ..style = PaintingStyle.fill;

      final startAngle = -math.pi / 2;
      final startX = center.dx + radius * math.cos(startAngle);
      final startY = center.dy + radius * math.sin(startAngle);
      canvas.drawCircle(Offset(startX, startY), 8, startDotPaint);
    }

    if (progress > 0.9) {
      final endDotPaint = Paint()
        ..color = const Color(0xFFF06292)
        ..style = PaintingStyle.fill;

      final endAngle = -math.pi / 2 + sweepAngle;
      final endX = center.dx + radius * math.cos(endAngle);
      final endY = center.dy + radius * math.sin(endAngle);
      canvas.drawCircle(Offset(endX, endY), 8, endDotPaint);
    }
  }

  @override
  bool shouldRepaint(CircularSleepScorePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.score != score;
  }
}
