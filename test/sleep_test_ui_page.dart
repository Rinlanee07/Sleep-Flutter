// test/sleep_test_ui_page.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'sleep_data_test_helper.dart';
import '../lib/data/db_helper.dart';

/// หน้าทดสอบสำหรับนักพัฒนา
/// ใช้สร้างข้อมูลจำลองเพื่อทดสอบการทำงานของกราฟและสถิติ
class SleepTestUIPage extends StatefulWidget {
  const SleepTestUIPage({Key? key}) : super(key: key);

  @override
  State<SleepTestUIPage> createState() => _SleepTestUIPageState();
}

class _SleepTestUIPageState extends State<SleepTestUIPage> {
  final SleepDataTestHelper _testHelper = SleepDataTestHelper();
  final DatabaseHelper _db = DatabaseHelper();
  
  bool _isLoading = false;
  String _statusMessage = '';
  
  // สถิติข้อมูล
  int _sessionsCount = 0;
  int _sensorDataCount = 0;
  int _moodsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final database = await _db.database;
    
    final sessions = await database.query('sleep_sessions');
    final sensorData = await database.query('sleep_sensor_data');
    final moods = await database.query('morning_moods');
    
    setState(() {
      _sessionsCount = sessions.length;
      _sensorDataCount = sensorData.length;
      _moodsCount = moods.length;
    });
  }

  Future<void> _runTest(Future<void> Function() testFunction, String successMessage) async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'กำลังประมวลผล...';
    });

    try {
      await testFunction();
      await _loadStats();
      
      setState(() {
        _statusMessage = successMessage;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text(successMessage)),
              ],
            ),
            backgroundColor: const Color(0xFF4CAF50),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'เกิดข้อผิดพลาด: $e';
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        title: const Text('🧪 ทดสอบข้อมูลการนอน'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStats,
            tooltip: 'รีเฟรชสถิติ',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(4.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // สถิติปัจจุบัน
              _buildStatsCard(),
              SizedBox(height: 3.h),

              // สถานะ
              if (_statusMessage.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(3.w),
                  margin: EdgeInsets.only(bottom: 3.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1D1F33),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF2196F3).withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isLoading ? Icons.hourglass_empty : Icons.info,
                        color: const Color(0xFF2196F3),
                      ),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: Text(
                          _statusMessage,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // ปุ่มทดสอบต่างๆ
              Text(
                'เครื่องมือทดสอบ',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 2.h),

              _buildTestButton(
                icon: Icons.calendar_month,
                title: 'สร้างข้อมูล 7 วันล่าสุด',
                description: 'สร้างข้อมูลการนอนย้อนหลัง 7 วัน\nเหมาะสำหรับทดสอบกราฟรายสัปดาห์',
                color: const Color(0xFF2196F3),
                onPressed: _isLoading
                    ? null
                    : () => _runTest(
                          () => _testHelper.generateTestSleepData(days: 7),
                          'สร้างข้อมูล 7 วันสำเร็จ!',
                        ),
              ),

              SizedBox(height: 2.h),

              _buildTestButton(
                icon: Icons.today,
                title: 'สร้างข้อมูลวันนี้ (8 ชม.)',
                description: 'สร้างข้อมูล 8 ชั่วโมงย้อนหลังจากตอนนี้\n⭐ เหมาะสำหรับทดสอบกราฟ Real-time',
                color: const Color(0xFFFF9800),
                onPressed: _isLoading
                    ? null
                    : () => _runTest(
                          () => _testHelper.generateTodayRealtimeData(),
                          'สร้างข้อมูลวันนี้สำเร็จ!\nไปดูที่หน้าสถิติ',
                        ),
              ),

              SizedBox(height: 2.h),

              _buildTestButton(
                icon: Icons.calendar_view_month,
                title: 'สร้างข้อมูล 30 วัน',
                description: 'สร้างข้อมูลการนอนย้อนหลัง 30 วัน\nเหมาะสำหรับทดสอบสถิติรายเดือน',
                color: const Color(0xFF9C27B0),
                onPressed: _isLoading
                    ? null
                    : () => _runTest(
                          () => _testHelper.generateTestSleepData(days: 30),
                          'สร้างข้อมูล 30 วันสำเร็จ!',
                        ),
              ),

              SizedBox(height: 3.h),

              // ปุ่มจัดการข้อมูล
              Text(
                'จัดการข้อมูล',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 2.h),

              _buildTestButton(
                icon: Icons.delete_sweep,
                title: 'ลบข้อมูลทั้งหมด',
                description: 'ลบข้อมูลการนอนทั้งหมดในฐานข้อมูล',
                color: const Color(0xFFFF5252),
                onPressed: _isLoading
                    ? null
                    : () async {
                        final confirmed = await _showConfirmDialog();
                        if (confirmed == true) {
                          await _runTest(
                            () => _testHelper.clearAllTestData(),
                            'ลบข้อมูลทั้งหมดแล้ว',
                          );
                        }
                      },
              ),

              SizedBox(height: 2.h),

              _buildTestButton(
                icon: Icons.bar_chart,
                title: 'แสดงสถิติในคอนโซล',
                description: 'แสดงรายละเอียดข้อมูลใน Debug Console',
                color: const Color(0xFF607D8B),
                onPressed: _isLoading
                    ? null
                    : () async {
                        await _testHelper.printDatabaseStats();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('ดูรายละเอียดใน Debug Console'),
                          ),
                        );
                      },
              ),

              SizedBox(height: 3.h),

              // คำแนะนำ
              Container(
                padding: EdgeInsets.all(3.w),
                decoration: BoxDecoration(
                  color: const Color(0xFF1D1F33),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFFFC107).withOpacity(0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.lightbulb,
                          color: Color(0xFFFFC107),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'คำแนะนำการทดสอบ',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 2.h),
                    _buildTipItem('1. กด "สร้างข้อมูลวันนี้" เพื่อทดสอบกราฟ 8 ชม.'),
                    _buildTipItem('2. ไปที่หน้า "สถิติการนอน" เพื่อดูกราฟ'),
                    _buildTipItem('3. กราฟควรแสดงจุดข้อมูลทันที'),
                    _buildTipItem('4. ถ้ากราฟไม่แสดง ให้ดูใน Debug Console'),
                  ],
                ),
              ),

              SizedBox(height: 2.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsCard() {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1D1F33), Color(0xFF2C3E50)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.storage,
                  color: Color(0xFF4CAF50),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'สถิติฐานข้อมูล',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                'Sessions',
                _sessionsCount.toString(),
                Icons.nights_stay,
                const Color(0xFF2196F3),
              ),
              _buildStatItem(
                'Data Points',
                _sensorDataCount.toString(),
                Icons.show_chart,
                const Color(0xFFFF9800),
              ),
              _buildStatItem(
                'Moods',
                _moodsCount.toString(),
                Icons.sentiment_satisfied,
                const Color(0xFF9C27B0),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white60,
            fontSize: 10.sp,
          ),
        ),
      ],
    );
  }

  Widget _buildTestButton({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: const Color(0xFF1D1F33),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: EdgeInsets.all(3.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: color.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isLoading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(Icons.arrow_forward_ios, color: color, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTipItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_outline,
            color: Color(0xFFFFC107),
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showConfirmDialog() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1D1F33),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning, color: Color(0xFFFF5252)),
            SizedBox(width: 12),
            Text(
              'ยืนยันการลบ',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: const Text(
          'คุณต้องการลบข้อมูลการนอนทั้งหมดใช่หรือไม่?\nการกระทำนี้ไม่สามารถย้อนกลับได้',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5252),
            ),
            child: const Text('ลบทั้งหมด'),
          ),
        ],
      ),
    );
  }
}
