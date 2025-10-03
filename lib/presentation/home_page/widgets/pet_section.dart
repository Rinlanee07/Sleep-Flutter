import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class pet_animation extends StatelessWidget {
  final Color peachColor;

  const pet_animation({super.key, required this.peachColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: const Color(0xffeee1df),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(35),
        ),
      ),
      child: Column(
        children: [
          // Back Arrow
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.brown,
                  size: 25,
                ),
                onPressed: () {},
              ),
            ],
          ),
          // Cat image
          Image.asset(
            'assets/2.png',
            height: 140,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 12),
          // Page Indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.center
          ),
        ],
      ),
    );
  }
}