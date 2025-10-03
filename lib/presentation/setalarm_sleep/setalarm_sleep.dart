import 'package:flutter/material.dart';
import 'dart:math';

import '../../widgets/app_background.dart';

/// หน้าจอ Add Alarm สำหรับตั้งค่าเวลานอนและเวลาปลุก
class AddAlarmPage extends StatefulWidget {
  @override
  _AddAlarmPageState createState() => _AddAlarmPageState();
}

class _AddAlarmPageState extends State<AddAlarmPage> {
  /// เวลานอน (Bedtime)
  TimeOfDay bedTime = TimeOfDay(hour: 12, minute: 0);
  
  /// เวลาแจ้งเตือนปลุก (Alarm)
  TimeOfDay alarmTime = TimeOfDay(hour: 8, minute: 30);

  /// ฟังก์ชันคำนวณช่วงเวลานอน (เวลาระหว่าง Bedtime ถึง Alarm)
  String getSleepDuration() {
    final bedMinutes = bedTime.hour * 60 + bedTime.minute;
    final alarmMinutes = alarmTime.hour * 60 + alarmTime.minute;
    int diff = alarmMinutes - bedMinutes;
    if (diff <= 0) diff += 24 * 60; // กรณีผ่านเที่ยงคืน
    final hours = diff ~/ 60;
    final minutes = diff % 60;
    return '${hours}h ${minutes}m';
  }

  /// ฟังก์ชันเมื่อกดเลือกเวลา Bedtime
  Future<void> pickBedTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: bedTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.dark(
            primary: Colors.deepPurpleAccent,
            onPrimary: Colors.white,
            onSurface: Colors.white,
          ),
        ),
        child: child ?? Container(),
      ),
    );
    if (picked != null) {
      setState(() {
        bedTime = picked;
      });
    }
  }

  /// ฟังก์ชันเมื่อกดเลือกเวลา Alarm
  Future<void> pickAlarmTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: alarmTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.dark(
            primary: Colors.pinkAccent,
            onPrimary: Colors.white,
            onSurface: Colors.white,
          ),
        ),
        child: child ?? Container(),
      ),
    );
    if (picked != null) {
      setState(() {
        alarmTime = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // ใช้ AppBackground และตั้งค่า Scaffold โปร่งใส เหมือนหน้า main
    return AppBackground(
      blurAmount: 20.0,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Add Alarm'),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: () {
                // บันทึกการตั้งค่าและกลับหน้าเดิม
                Navigator.pop(context, {'bedTime': bedTime, 'alarmTime': alarmTime});
              },
            ),
          ],
        ),

        /// Body แสดงเวลานอน เวลาปลุก และ Dialtime
        body: SafeArea(
          child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          /// เวลา Bedtime และ Alarm พร้อมไอคอน
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                /// Bedtime ตรงซ้าย
                InkWell(
                  onTap: pickBedTime,
                  child: Column(
                    children: [
                      const Icon(Icons.bedtime, color: Colors.deepPurpleAccent),
                      const SizedBox(height: 6),
                      Text(
                        'Bedtime',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatTime(bedTime),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                    ],
                  ),
                ),

                /// Alarm ตรงขวา
                InkWell(
                  onTap: pickAlarmTime,
                  child: Column(
                    children: [
                      const Icon(Icons.notifications, color: Colors.pinkAccent),
                      const SizedBox(height: 6),
                      Text(
                        'Alarm',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatTime(alarmTime),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          /// Spacer
          const SizedBox(height: 32),

          /// วงกลมสำหรับแสดง Dialtime แบบวงกลม พร้อมแถบสี (Bedtime สีม่วงทางซ้าย, Alarm สีชมพูทางขวา)
          Center(
            child: SizedBox(
              width: 280,
              height: 280,
              child: SleepDial(
                bedTime: bedTime,
                alarmTime: alarmTime,
              ),
            ),
          ),

          /// Text แสดงระยะเวลานอนตรงกลางวงกลม
          Positioned.fill(
            child: Center(
              child: Text(
                getSleepDuration(),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
          ),
        ),
      ),
    );
  }

  /// ฟังก์ชันแปลง TimeOfDay เป็น String รูปแบบ 12 ชั่วโมง เช่น 8:30am, 12:00pm
  static String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'am' : 'pm';
    return '$hour:$minute$period';
  }
}

/// วิดเจ็ตสำหรับแสดงวงกลม Dialtime แสดงเวลานอนและเวลาปลุกพร้อมแถบสี
/// ใช้ CustomPainter เพื่อวาดวงกลมพร้อม progress สีม่วงและชมพู
class SleepDial extends StatelessWidget {
  final TimeOfDay bedTime;
  final TimeOfDay alarmTime;

  const SleepDial({
    Key? key,
    required this.bedTime,
    required this.alarmTime,
  }) : super(key: key);

  /// ฟังก์ชันแปลง TimeOfDay เป็นนาทีของวัน (0-1439)
  int _timeToMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  @override
  Widget build(BuildContext context) {
    final bedMinutes = _timeToMinutes(bedTime);
    final alarmMinutes = _timeToMinutes(alarmTime);
    int sleepDuration = alarmMinutes - bedMinutes;
    if (sleepDuration <= 0) sleepDuration += 24 * 60;

    /// เริ่มต้นมุมของ bedTime (แปลงเป็นองศาบนวงกลม 360 องศา)
    /// 0 นาที = 270 องศาที่ตำแหน่ง 12 นาฬิกา (Flutter ใช้มุม 0 ที่ด้านขวา)
    double startAngle = ((bedMinutes / (24 * 60)) * 360 - 90) * (3.141592653589793 / 180);
    /// มุม sweep ของเวลานอน (อัตราส่วนเวลานอนจาก 24 ชม.)
    double sweepAngle = (sleepDuration / (24 * 60)) * 2 * 3.141592653589793;

    return Stack(
      alignment: Alignment.center,
      children: [
        /// วงกลมพื้นหลังสีดำอมเทา
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black54,
          ),
        ),

        /// วงกลมหรือแถบเวลานอน (progress สีม่วงและชมพู)
        CustomPaint(
          size: const Size(280, 280),
          painter: _SleepDialPainter(startAngle, sweepAngle),
        ),

        /// ไอคอนเตียง (Bedtime) ตำแหน่งตรงมุมวงกลมฝั่งเริ่มต้นของ sweepAngle
        Positioned(
          left: 280 / 2 + 120 * cos(startAngle) - 16,
          top: 280 / 2 + 120 * sin(startAngle) - 16,
          child: const Icon(
            Icons.bedtime,
            color: Colors.deepPurpleAccent,
            size: 32,
          ),
        ),

        /// ไอคอนกระดิ่ง (Alarm) ตำแหน่งตรงมุมวงกลมฝั่งสิ้นสุดของ sweepAngle
        Positioned(
          left: 280 / 2 + 120 * cos(startAngle + sweepAngle) - 16,
          top: 280 / 2 + 120 * sin(startAngle + sweepAngle) - 16,
          child: const Icon(
            Icons.notifications,
            color: Colors.pinkAccent,
            size: 32,
          ),
        ),

        /// ตัวเลขชุดเวลาบนวงกลม (12, 6) ถ้าอยากเพิ่มตัวเลขตรงวงกลมให้แก้เพิ่มเติมได้อีก
      ],
    );
  }
}

class _SleepDialPainter extends CustomPainter {
  final double startAngle;
  final double sweepAngle;

  _SleepDialPainter(this.startAngle, this.sweepAngle);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 20;

    /// วาดวงกลมพื้นผิวสีเทาเข้ม
    final bgPaint = Paint()
      ..color = Colors.grey.shade800
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, bgPaint);

    /// วาดวงกลมวงนอกของ track (สีดำโปร่งๆ)
    final trackPaint = Paint()
      ..color = Colors.black45
      ..style = PaintingStyle.stroke
      ..strokeWidth = 40;
    canvas.drawCircle(center, radius, trackPaint);

    /// วาดส่วนสีม่วง (Bedtime)
    final bedPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Colors.deepPurpleAccent, Colors.purpleAccent],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 40;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bedPaint,
    );

    /// วาดแถบแสดงเวลาปลุกสีชมพู (เป็นการต่อเนื่องกันเลย)
    final alarmPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Colors.pinkAccent, Colors.pinkAccent],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 40;

    // สำหรับวงนี้เราวาด arc ต่อเนื่องเลย แต่เพื่อความตรงกับภาพ ขอเว้นไว้โค้ดนี้ เพื่ออนาคตขยาย

    // canvas.drawArc(
    //   Rect.fromCircle(center: center, radius: radius),
    //   position,
    //   sweep,
    //   false,
    //   alarmPaint,
    // );
  }

  @override
  bool shouldRepaint(covariant _SleepDialPainter oldDelegate) {
    return oldDelegate.startAngle != startAngle || oldDelegate.sweepAngle != sweepAngle;
  }
}