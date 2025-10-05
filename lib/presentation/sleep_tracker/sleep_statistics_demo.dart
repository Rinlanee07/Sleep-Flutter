// lib/presentation/sleep_tracker/sleep_statistics_demo.dart
// ไฟล์ตัวอย่างสำหรับทดสอบหน้าสถิติการนอนหลับ
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'sleep_statistics_page.dart';

void main() {
  runApp(const SleepStatisticsDemo());
}

class SleepStatisticsDemo extends StatelessWidget {
  const SleepStatisticsDemo({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, deviceType) {
        return MaterialApp(
          title: 'Sleep Statistics Demo',
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: const Color(0xFF0A0E21),
            cardColor: const Color(0xFF1D1F33),
            dividerColor: Colors.white.withOpacity(0.1),
          ),
          home: const SleepStatisticsPage(),
        );
      },
    );
  }
}
