import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'widgets/app_background.dart';
import 'widgets/custom_bottom_bar.dart';

// หน้าต่างๆ ที่ใช้ในแอป
import 'presentation/home_page/home_page.dart';
//import 'presentation/setalarm_sleep/setalarm_sleep.dart';
import 'presentation/mood_score/MoodScore_page.dart'; // 👈 ใช้ชื่อไฟล์ตามที่คุณมี
import 'presentation/sleep_goals/sleep_goals.dart';
import 'presentation/sleep_tracker/sleep_statistics_page.dart';
import 'presentation/pet_detail/pet_detail_page.dart';

// Services
import 'presentation/sleep_tracker/services/sleep_tracker_manager.dart';
import 'presentation/sleep_tracker/services/sleep_api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
          // 👇 เพิ่ม route สำหรับ mood-score ที่นี่
          routes: {
            '/home': (context) => const HomeScreen(),
            '/mood-score': (context) =>
                MoodScorePage(), // ไม่ใช้ const เพราะอาจรับพารามิเตอร์
          },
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

  final List<Widget> _pages = [
    PetDetailPage(), // index 0
    MoodScorePage(), // index 1
    HomePage(), // index 2
    SleepGoalsPage(), // index 3
    SleepStatisticsPage(), // index 4
  ];

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      blurAmount: 20.0,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        body: SafeArea(child: _pages[_currentIndex]),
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
      final sleepApi = SleepApiService();

      if (!mounted) return;
      final shouldProceed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF1D1F33),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF953B).withOpacity(0.2),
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
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ติดตามการนอนอัตโนมัติ',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'วิเคราะห์คุณภาพการนอน',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 20),
                  const SizedBox(width: 8),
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

      await sleepApi.requestPermission();
      await Future.delayed(const Duration(milliseconds: 500));

      final hasPermission = await sleepApi.checkPermission();

      if (!mounted) return;

      if (!hasPermission) {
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

      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/home');
    } catch (e) {
      debugPrint('Error requesting permission: $e');
      if (!mounted) return;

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
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FractionallySizedBox(
              widthFactor: 0.8,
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
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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
    );
  }
}
