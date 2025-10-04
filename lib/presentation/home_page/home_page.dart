import 'package:flutter/material.dart';
import '../../widgets/app_background.dart';
import 'widgets/pet_section.dart';
import 'widgets/menu_section.dart';
import 'widgets/sleep_chart_section.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Theme colors for this page
  final Color _peachColor = const Color(0xFFEEE1DF);

  @override
  Widget build(BuildContext context) {
    // ใช้ AppBackground เป็นพื้นหลัง และตั้งค่า Scaffold ให้เหมือน main.dart
    return AppBackground(
      blurAmount: 20.0,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        body: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                // ส่วนบนจาก pet_section.dart
                pet_animation(peachColor: _peachColor),

                // ส่วนกราฟและเปอร์เซ็นต์การนอน
                SleepChartSection(peachColor: _peachColor),

                // ส่วนเมนูด้านล่าง
                MenuSection(
                  backgroundColor: Colors.transparent,
                  peachColor: _peachColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

