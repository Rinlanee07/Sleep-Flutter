import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';


/// สร้าง background หลักของการใช้งาน
/// AppBackground widget (ใช้โค้ดของคุณ แต่รวมไว้ในไฟล์เดียวเพื่อให้รันได้)
class AppBackground extends StatefulWidget {
  final Widget child;
  final double blurAmount;

  const AppBackground({
    super.key,
    required this.child,
    this.blurAmount = 20.0,
  });

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground> {

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // พื้นหลังสีน้ำเงินมืดแบบท้องฟ้ายามค่ำคืน
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF0A1128), // น้ำเงินเข้มมาก (ท้องฟ้ายามค่ำคืน)
                Color(0xFF001F54) // น้ำเงินเข้ม
              ],
              stops: [0.0, 0.3],
            ),
          ),
        ),

        // GIF พื้นหลัง (ดาวเคลื่อนไหว)
        Image.asset(
          'assets/animations/twinkle stars.gif',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            // ถ้าไม่เจอไฟล์ GIF ให้แสดงดาวแบบเดิม
            return CustomPaint(
              painter: StarsPainter(),
              size: Size.infinite,
            );
          },
        ),

        // Overlay สีเข้มเล็กน้อยเพื่อให้ content อ่านง่าย
        Container(
          color: Colors.black.withOpacity(0.2),
        ),
        // BackdropFilter เบลอเบาๆ
        BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: widget.blurAmount * 0.3, // ลด blur ลงเพื่อให้เห็น GIF ชัดขึ้น
            sigmaY: widget.blurAmount * 0.3,
          ),
          child: Container(
            color: Colors.transparent,
          ),
        ),

        // เนื้อหาจริง
        widget.child,
      ],
    );
  }
}

/// Custom Painter สำหรับวาดดาวบนท้องฟ้า
class StarsPainter extends CustomPainter {
  final math.Random _random = math.Random(42); // ใช้ seed เพื่อให้ดาวอยู่ตำแหน่งเดิมเสมอ

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // วาดดาว 150 ดวง
    for (int i = 0; i < 150; i++) {
      final x = _random.nextDouble() * size.width;
      final y = _random.nextDouble() * size.height;
      final radius = _random.nextDouble() * 1.5 + 0.5; // ขนาดดาว 0.5-2.0
      final opacity = _random.nextDouble() * 0.5 + 0.5; // ความโปร่งใส 0.5-1.0

      paint.color = Colors.white.withOpacity(opacity);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }

    // วาดดาวใหญ่พิเศษ (ดาวสว่าง) 20 ดวง
    for (int i = 0; i < 20; i++) {
      final x = _random.nextDouble() * size.width;
      final y = _random.nextDouble() * size.height;
      final radius = _random.nextDouble() * 2.0 + 1.5; // ขนาดดาว 1.5-3.5

      // วาดเงาดาว (glow effect)
      final glowPaint = Paint()
        ..color = Colors.white.withOpacity(0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(x, y), radius * 2, glowPaint);

      // วาดดาว
      paint.color = Colors.white.withOpacity(0.9);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false; // ดาวไม่เปลี่ยนตำแหน่ง
  }
}
