import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'widgets/app_background.dart';
// ถ้าไฟล์ bottombar ของคุณชื่อ/ที่ตั้งต่างออกไป ให้แก้ path ตรงนี้
import 'widgets/custom_bottom_bar.dart'; // <-- ตรวจสอบว่าไฟล์นี้มี class CustomBottomBar
// นำเข้า HomePage ที่เราสร้างไว้ เพื่อให้ tab Dashboard แสดงหน้านี้
import 'presentation/home_page/home_page.dart';
// นำเข้า SleepTrackerPage เพื่อใช้กับแท็บ Stats
import 'presentation/setalarm_sleep/setalarm_sleep.dart';
import 'presentation/mood_score/MoodScore_page.dart';
import 'presentation/sleep_goals/sleep_goals.dart';


void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, deviceType) {
        return MaterialApp(
          title: 'App Sleep Demo',
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark(),
          home: const HomeScreen(),
        );
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {         
  int _currentIndex = 0;

  // ตัวอย่างเนื้อหาแบบง่าย ๆ สำหรับแต่ละ index
  // index 0 = Dashboard → ให้แสดง HomePage
  // index 1 = Notifications (ตัวอย่าง)
  // index 2 = Music (ตัวอย่าง)
  // index 3 = Stats (ตัวอย่าง)
  final List<Widget> _pages = [
    // เมื่อเลือกปุ่ม Dashboard ใน CustomBottomBar (index 0)
    // จะเปลี่ยน _currentIndex เป็น 0 และแสดง HomePage ที่นี่
    HomePage(),
    SleepSummaryPage(),
    AddAlarmPage(),
    // Stats tab → แสดงหน้า sleep analysis
    SleepGoalsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      blurAmount: 20.0,
      child: Scaffold(
        // โปร่งใสเพื่อเห็น background
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,

        // แสดงเนื้อหาตาม tab ที่เลือกจาก CustomBottomBar
        // _currentIndex จะถูกอัปเดตใน onTap ด้านล่าง
        body: SafeArea(
          child: _pages[_currentIndex],
        ),

        // เอา CustomBottomBar มาใช้เป็น bottomNavigationBar
        // ห่อด้วย SafeArea เพื่อไม่ให้ติดกับขอบล่างของอุปกรณ์
        bottomNavigationBar: SafeArea(
          child: CustomBottomBar(
            currentIndex: _currentIndex,
            onTap: (int index) {
              // เมื่อกดไอคอนที่ bottom bar
              // index 0 = Dashboard → จะแสดง HomePage ตามที่เรากำหนดใน _pages
              // index อื่น ๆ เป็นหน้าตัวอย่าง สามารถเปลี่ยนไปเป็นหน้าอื่นได้
              setState(() {
                _currentIndex = index;
              });
            },
          ),
        ),
      ),
    );
  }
}
