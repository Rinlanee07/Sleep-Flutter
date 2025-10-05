// lib/presentation/sleep_tracker/widgets/modern_sleep_chart_painter.dart
import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Custom Painter สำหรับวาดกราฟการนอน
/// แสดงข้อมูลคุณภาพการนอนในช่วง 8 ชั่วโมงล่าสุด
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
