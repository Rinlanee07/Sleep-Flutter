// lib/presentation/sleep_tracker/widgets/sleep_pie_chart_painter.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Painter สำหรับวาดกราฟวงกลมแสดงสัดส่วนการนอน
class SleepPieChartPainter extends CustomPainter {
  final int deepMinutes;
  final int lightMinutes;
  final int remMinutes;
  final int awakeMinutes;
  final double totalHours;

  SleepPieChartPainter({
    required this.deepMinutes,
    required this.lightMinutes,
    required this.remMinutes,
    required this.awakeMinutes,
    required this.totalHours,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 20;
    final innerRadius = radius * 0.6; // สำหรับทำเป็น Donut Chart

    final totalMinutes = deepMinutes + lightMinutes + remMinutes + awakeMinutes;
    if (totalMinutes == 0) return;

    // สีสำหรับแต่ละ stage
    final deepColor = const Color(0xFF1976D2); // น้ำเงินเข้ม
    final lightColor = const Color(0xFF42A5F5); // น้ำเงินอ่อน
    final remColor = const Color(0xFF9C27B0); // ม่วง
    final awakeColor = const Color(0xFFFF9800); // ส้ม

    double startAngle = -math.pi / 2; // เริ่มจากด้านบน

    // วาดแต่ละส่วน
    final sections = [
      {'minutes': deepMinutes, 'color': deepColor, 'label': 'นอนลึก'},
      {'minutes': lightMinutes, 'color': lightColor, 'label': 'นอนตื้น'},
      {'minutes': remMinutes, 'color': remColor, 'label': 'REM'},
      {'minutes': awakeMinutes, 'color': awakeColor, 'label': 'ตื่น'},
    ];

    for (final section in sections) {
      final minutes = section['minutes'] as int;
      if (minutes == 0) continue;

      final sweepAngle = (minutes / totalMinutes) * 2 * math.pi;
      final color = section['color'] as Color;

      // วาดส่วนของวงกลม
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      startAngle += sweepAngle;
    }

    // วาดวงกลมตรงกลาง (ทำให้เป็น Donut)
    final innerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, innerRadius, innerPaint);

    // วาดข้อความตรงกลาง
    _drawCenterText(canvas, center, totalHours);
  }

  void _drawCenterText(Canvas canvas, Offset center, double hours) {
    // วาดชั่วโมง
    final hourTextPainter = TextPainter(
      text: TextSpan(
        text: hours.toStringAsFixed(1),
        style: const TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1976D2),
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    hourTextPainter.layout();
    hourTextPainter.paint(
      canvas,
      Offset(
        center.dx - hourTextPainter.width / 2,
        center.dy - hourTextPainter.height - 5,
      ),
    );

    // วาดคำว่า "ชั่วโมง"
    final labelTextPainter = TextPainter(
      text: const TextSpan(
        text: 'ชั่วโมง',
        style: TextStyle(
          fontSize: 14,
          color: Colors.grey,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    labelTextPainter.layout();
    labelTextPainter.paint(
      canvas,
      Offset(
        center.dx - labelTextPainter.width / 2,
        center.dy + 5,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant SleepPieChartPainter oldDelegate) {
    return oldDelegate.deepMinutes != deepMinutes ||
        oldDelegate.lightMinutes != lightMinutes ||
        oldDelegate.remMinutes != remMinutes ||
        oldDelegate.awakeMinutes != awakeMinutes;
  }
}
