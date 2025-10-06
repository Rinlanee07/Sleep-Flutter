import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'widgets/app_background.dart';
// ถ้าไฟล์ bottombar ของคุณชื่อ/ที่ตั้งต่างออกไป ให้แก้ path ตรงนี้
import 'widgets/custom_bottom_bar.dart'; // <-- ตรวจสอบว่าไฟล์นี้มี class CustomBottomBar
// นำเข้า HomePage ที่เราสร้างไว้ เพื่อให้ tab Dashboard แสดงหน้านี้
import 'presentation/home_page/home_page.dart';
// นำเข้า SleepTrackerPage เพื่อใช้กับแท็บ Stats
// import 'presentation/setalarm_sleep/setalarm_sleep.dart';
import 'presentation/mood_score/MoodScore_page.dart';
import 'presentation/sleep_goals/sleep_goals.dart';
import 'presentation/sleep_tracker/sleep_statistics_page.dart';
// นำเข้า Sleep Tracker Manager สำหรับการติดตามอัตโนมัติ
import 'presentation/sleep_tracker/services/sleep_tracker_manager.dart';
import 'presentation/sleep_tracker/services/sleep_api_service.dart';
// import 'presentation/mood_score/MoodScore_page.dart';
import 'presentation/pet_detail/pet_detail_page.dart';

// import '../test/sleep_test_ui_page.dart';

void main() async {
  // ต้องเรียก WidgetsFlutterBinding.ensureInitialized() ก่อนใช้ async ใน main
  WidgetsFlutterBinding.ensureInitialized();

  // เริ่มต้น Sleep Tracker Manager
  // Service นี้จะทำงานในพื้นหลังและติดตามการนอนอัตโนมัติตามเวลาที่ตั้งไว้
  await SleepTrackerManager().initialize();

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
          home: const GetStartedScreen(),
          routes: {'/home': (context) => const HomeScreen()},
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
    // index 0 = Dashboard → HomePage
    PetDetailPage(),
    MoodScorePage(),
    HomePage(),
    SleepGoalsPage(),
    SleepStatisticsPage(),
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
        body: SafeArea(child: _pages[_currentIndex]),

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

// =============== GET STARTED SCREEN ===============
class GetStartedScreen extends StatefulWidget {
  const GetStartedScreen({super.key});

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen> {
  bool _isRequestingPermission = false;

  Future<void> _onGetStarted() async {
    setState(() => _isRequestingPermission = true);

    try {
      // ขอ Permission สำหรับการติดตามการนอน
      final sleepApi = SleepApiService();

      // แสดง Dialog อธิบายก่อนขอ Permission
      if (!mounted) return;
      final shouldProceed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: const Color.fromARGB(61, 51, 56, 113),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF953B),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.bedtime,
                  color: Color(0xFFFF953B),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'ขออนุญาตติดตามการนอน',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'แอปต้องการสิทธิ์ในการเข้าถึง Activity Recognition เพื่อ:',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ติดตามการนอนอัตโนมัติ',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'วิเคราะห์คุณภาพการนอน',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'บันทึกสถิติการนอนของคุณ',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'ยกเลิก',
                style: TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF953B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'อนุญาต',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );

      if (shouldProceed != true) {
        setState(() => _isRequestingPermission = false);
        return;
      }

      // ขอ Permission
      await sleepApi.requestPermission();

      // รอสักครู่ให้ permission dialog ปิด
      await Future.delayed(const Duration(milliseconds: 500));

      // ตรวจสอบว่าได้รับ permission หรือไม่
      final hasPermission = await sleepApi.checkPermission();

      if (!mounted) return;

      if (!hasPermission) {
        // แสดงข้อความเตือนถ้าไม่ได้รับ permission
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.warning, color: Colors.white),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'ไม่ได้รับสิทธิ์ในการติดตามการนอน\nคุณสามารถเปิดใช้งานได้ในการตั้งค่าภายหลัง',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFFF9800),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      } else {
        // แสดงข้อความสำเร็จ
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                const Text('ได้รับสิทธิ์แล้ว! พร้อมติดตามการนอนอัตโนมัติ'),
              ],
            ),
            backgroundColor: const Color(0xFF4CAF50),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }

      // ไปหน้าหลัก
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/home');
    } catch (e) {
      debugPrint('Error requesting permission: $e');
      if (!mounted) return;

      // แสดงข้อความ error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาด: $e'),
          backgroundColor: Colors.red,
        ),
      );

      setState(() => _isRequestingPermission = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    double spacing = screenSize.height * 0.015;

    return Scaffold(
      backgroundColor: const Color(0xFF1A255C),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              FractionallySizedBox(
                widthFactor: 1.0,
                child: Image.asset(
                  'assets/images/sweet_dreams_logo.png',
                  fit: BoxFit.contain,
                ),
              ),
              SizedBox(height: spacing),
              const Text(
                'Make you beautiful everyday',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  fontWeight: FontWeight.w300,
                ),
              ),
              SizedBox(height: spacing * 1.5),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (index) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index == 0 ? Colors.white : Colors.grey[400],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: spacing * 3),
              ElevatedButton(
                onPressed: _isRequestingPermission ? null : _onGetStarted,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF953B),
                  disabledBackgroundColor: Colors.grey,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 15,
                  ),
                ),
                child: _isRequestingPermission
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Text(
                        'GET STARTED',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
