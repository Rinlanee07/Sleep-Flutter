import 'dart:ui';
import 'package:flutter/material.dart';


/// สร้าง background หลักของการใช้งาน
class AppBackground extends StatelessWidget {
  final Widget child;
  final double blurAmount; // เพิ่มพารามิเตอร์สำหรับปรับระดับเบลอ

  const AppBackground({
    super.key,
    required this.child,
    this.blurAmount = 80.0, // ค่าเบลอเริ่มต้น
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Gradient หลักโทนม่วง–ส้ม–ชมพู–แดง
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF6A00F4), // ม่วง
                Color(0xFFFF6A00), // ส้ม
                Color(0xFFFF4D8D), // ชมพู
                Color(0xFFFF0033), // แดง
              ],
              stops: [0.1, 0.4, 0.7, 1.0],
            ),
          ),
        ),

        // Layer เบลอ
        BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blurAmount,
            sigmaY: blurAmount,
          ),
          child: Container(
            color: const Color.fromARGB(0, 161, 0, 0), // ให้สีโปร่งใสเพื่อเห็นพื้นหลังผ่าน
          ),
        ),

        // เนื้อหาแอป
        child,
      ],
    );
  }
}