// lib/presentation/sleep_tracker/widgets/environment_chart_painter.dart
import 'package:flutter/material.dart';

/// Custom Painter สำหรับวาดกราฟสภาพแวดล้อม (แสงและการเคลื่อนไหว)
class EnvironmentChartPainter extends CustomPainter {
  final List<Map<String, dynamic>>
  history; // expects keys: 't' (millis), 'l' (light 0-100), 'm' (motion 0-100)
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
    final bg = Paint()..color = const Color.fromARGB(113, 136, 146, 196);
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
    final highPaint = Paint()
      ..color = const Color(0xFFFFC107).withOpacity(0.08);
    canvas.drawRect(
      Rect.fromLTWH(left, yHighStart, w, top + h - yHighStart),
      highPaint,
    );

    // Prepare points
    final minT = nowMillis - windowMillis;
    final pts = history.where((e) => (e['t'] as int) >= minT).toList()
      ..sort((a, b) => (a['t'] as int).compareTo(b['t'] as int));

    // Light line (เส้นแสง - สีเหลือง)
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

    // Motion line (เส้นการเคลื่อนไหว - สีส้ม)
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

    // Y-axis labels (แกน Y - ค่า 0-100)
    final labelStyle = TextStyle(
      color: Colors.white.withOpacity(0.6),
      fontSize: 10,
    );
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

    // Time labels (แกน X - เวลา)
    for (int i = 0; i <= 4; i++) {
      final t = nowMillis - windowMillis + ((windowMillis / 4) * i).toInt();
      final dt = DateTime.fromMillisecondsSinceEpoch(t);
      final label =
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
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
