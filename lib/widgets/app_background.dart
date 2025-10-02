import 'dart:ui';
import 'package:flutter/material.dart';


/// สร้าง background หลักของการใช้งาน
/// AppBackground widget (ใช้โค้ดของคุณ แต่รวมไว้ในไฟล์เดียวเพื่อให้รันได้)
class AppBackground extends StatelessWidget {
  final Widget child;
  final double blurAmount;

  const AppBackground({
    super.key,
    required this.child,
    this.blurAmount = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.fromARGB(209, 22, 11, 37),
                Color.fromARGB(255, 107, 74, 151),
                Color.fromARGB(192, 50, 29, 102),
                Color.fromARGB(198, 25, 20, 36),
              ],
              stops: [0.1, 0.4, 0.7, 1.0],
            ),
          ),
        ),

        // BackdropFilter ต้องมี child เพื่อให้ทำงาน — ใช้ Container โปร่งใส
        BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blurAmount,
            sigmaY: blurAmount,
          ),
          child: Container(
            color: Colors.transparent,
          ),
        ),

        // เนื้อหาแอป (AppBar / body) จะมาทับด้านบน
        child,
      ],
    );
  }
}
