import 'package:flutter/material.dart';
import 'dart:ui';
import 'widgets/app_background.dart';
// ถ้าไฟล์ bottombar ของคุณชื่อ/ที่ตั้งต่างออกไป ให้แก้ path ตรงนี้
import 'widgets/custom_bottom_bar.dart'; // <-- ตรวจสอบว่าไฟล์นี้มี class CustomBottomBar

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App Sleep Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const HomeScreen(),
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
  static const List<Widget> _pages = [
    Center(child: Text('Sleep', style: TextStyle(fontSize: 28, color: Colors.white))),
    Center(child: Text('Notifications', style: TextStyle(fontSize: 28, color: Colors.white))),
    Center(child: Text('Music', style: TextStyle(fontSize: 28, color: Colors.white))),
    Center(child: Text('Stats', style: TextStyle(fontSize: 28, color: Colors.white))),
  ];

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      blurAmount: 20.0,
      child: Scaffold(
        // โปร่งใสเพื่อเห็น background
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('App Sleep'),
          centerTitle: true,
        ),

        // แสดงเนื้อหา ตามหน้าที่เลือก (สามารถแก้เป็น widget จริงได้)
        body: SafeArea(
          child: _pages[_currentIndex],
        ),

        // เอา CustomBottomBar มาใช้เป็น bottomNavigationBar
        // ห่อด้วย SafeArea เพื่อไม่ให้ติดกับขอบล่างของอุปกรณ์
        bottomNavigationBar: SafeArea(
          child: CustomBottomBar(
            currentIndex: _currentIndex,
            onTap: (int index) {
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
