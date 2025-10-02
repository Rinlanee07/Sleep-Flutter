import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class AnimatedCharacterBox extends StatelessWidget {
  const AnimatedCharacterBox({super.key});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      width: double.infinity, // เต็มความกว้าง
      height: screenHeight / 4, // สูง 1/4 ของหน้าจอ
      decoration: BoxDecoration(
        color: Colors.black87, // พื้นหลังกล่อง
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Center(
        child: Lottie.asset(
          'assets/animations/sleep_character.json', // ใส่ไฟล์การ์ตูนอนิเมชัน
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
