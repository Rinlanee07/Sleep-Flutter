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
  TimeOfDay bedTime = TimeOfDay(hour: 22, minute: 0);
  
  /// เวลาแจ้งเตือนปลุก (Alarm)
  TimeOfDay alarmTime = TimeOfDay(hour: 6, minute: 30);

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

  /// ฟังก์ชันคำนวณเวลาที่เหลือจนถึง Bedtime
  String getTimeUntilBedtime() {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final bedMinutes = bedTime.hour * 60 + bedTime.minute;
    
    int diff = bedMinutes - currentMinutes;
    if (diff < 0) diff += 24 * 60; // กรณีเป็นวันถัดไป
    
    final hours = diff ~/ 60;
    final minutes = diff % 60;
    
    if (hours == 0) {
      return '$minutes นาที';
    }
    return '$hours ชั่วโมง $minutes นาที';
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

  /// Callback เมื่อลากปรับเวลา Bedtime
  void onBedTimeChanged(TimeOfDay newTime) {
    setState(() {
      bedTime = newTime;
    });
  }

  /// Callback เมื่อลากปรับเวลา Alarm
  void onAlarmTimeChanged(TimeOfDay newTime) {
    setState(() {
      alarmTime = newTime;
    });
  }

  @override
  Widget build(BuildContext context) {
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
                Navigator.pop(context, {'bedTime': bedTime, 'alarmTime': alarmTime});
              },
            ),
          ],
        ),

        body: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                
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
                            const Icon(Icons.bedtime, color: Colors.deepPurpleAccent, size: 28),
                            const SizedBox(height: 6),
                            Text(
                              'เวลานอน',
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
                            const Icon(Icons.notifications, color: Colors.pinkAccent, size: 28),
                            const SizedBox(height: 6),
                            Text(
                              'เวลาตื่น',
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

                const SizedBox(height: 32),

                /// วงกลมสำหรับแสดง Dialtime พร้อมการลาก
                Center(
                  child: SizedBox(
                    width: 320,
                    height: 320,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SleepDial(
                          bedTime: bedTime,
                          alarmTime: alarmTime,
                          onBedTimeChanged: onBedTimeChanged,
                          onAlarmTimeChanged: onAlarmTimeChanged,
                        ),
                        /// Text แสดงระยะเวลานอนตรงกลางวงกลม
                        Text(
                          getSleepDuration(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                /// ข้อมูลเพิ่มเติมเกี่ยวกับการนอน
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 32),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.timer, color: Colors.blueAccent, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'เวลาการนอนที่คาดหวัง',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        getSleepDuration(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Icon(Icons.access_time, color: Colors.orangeAccent, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'ใกล้ถึงเวลานอนอีก',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        getTimeUntilBedtime(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// ฟังก์ชันแปลง TimeOfDay เป็น String รูปแบบ 12 ชั่วโมง
  static String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'am' : 'pm';
    return '$hour:$minute$period';
  }
}

/// วิดเจ็ตสำหรับแสดงวงกลม Dialtime พร้อมการลากเพื่อปรับเวลา
class SleepDial extends StatefulWidget {
  final TimeOfDay bedTime;
  final TimeOfDay alarmTime;
  final Function(TimeOfDay) onBedTimeChanged;
  final Function(TimeOfDay) onAlarmTimeChanged;

  const SleepDial({
    Key? key,
    required this.bedTime,
    required this.alarmTime,
    required this.onBedTimeChanged,
    required this.onAlarmTimeChanged,
  }) : super(key: key);

  @override
  State<SleepDial> createState() => _SleepDialState();
}

class _SleepDialState extends State<SleepDial> {
  String? _draggingHandle; // 'bed' หรือ 'alarm'

  int _timeToMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  TimeOfDay _minutesToTime(int minutes) {
    minutes = minutes % (24 * 60);
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  void _handlePanUpdate(DragUpdateDetails details, Size size) {
    if (_draggingHandle == null) return;

    final center = Offset(size.width / 2, size.height / 2);
    final position = details.localPosition - center;
    
    // คำนวณมุมจากตำแหน่งที่สัมผัส
    double angle = atan2(position.dy, position.dx);
    // แปลงมุมเป็นนาที (0 องศา = 3 นาฬิกา, หมุนตามเข็มนาฬิกา)
    // ปรับมุมให้ 0 องศาอยู่ที่ 12 นาฬิกา (บน)
    angle = angle + pi / 2;
    if (angle < 0) angle += 2 * pi;
    
    int minutes = ((angle / (2 * pi)) * 24 * 60).round();
    
    // ปัดเป็น 15 นาทีเพื่อให้ลากได้ง่าย
    minutes = (minutes / 15).round() * 15;
    
    final newTime = _minutesToTime(minutes);
    
    if (_draggingHandle == 'bed') {
      widget.onBedTimeChanged(newTime);
    } else if (_draggingHandle == 'alarm') {
      widget.onAlarmTimeChanged(newTime);
    }
  }

  void _handlePanStart(DragStartDetails details, Size size, double bedAngle, double alarmAngle) {
    final center = Offset(size.width / 2, size.height / 2);
    final position = details.localPosition - center;
    
    double angle = atan2(position.dy, position.dx);
    
    // คำนวณระยะห่างจาก handle แต่ละตัว
    double bedDiff = (angle - bedAngle).abs();
    if (bedDiff > pi) bedDiff = 2 * pi - bedDiff;
    
    double alarmDiff = (angle - alarmAngle).abs();
    if (alarmDiff > pi) alarmDiff = 2 * pi - alarmDiff;
    
    // เลือก handle ที่ใกล้ที่สุด
    if (bedDiff < alarmDiff && bedDiff < 0.3) {
      _draggingHandle = 'bed';
    } else if (alarmDiff < 0.3) {
      _draggingHandle = 'alarm';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bedMinutes = _timeToMinutes(widget.bedTime);
    final alarmMinutes = _timeToMinutes(widget.alarmTime);
    int sleepDuration = alarmMinutes - bedMinutes;
    if (sleepDuration <= 0) sleepDuration += 24 * 60;

    double startAngle = ((bedMinutes / (24 * 60)) * 2 * pi) - pi / 2;
    double sweepAngle = (sleepDuration / (24 * 60)) * 2 * pi;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        
        return GestureDetector(
          onPanStart: (details) => _handlePanStart(details, size, startAngle, startAngle + sweepAngle),
          onPanUpdate: (details) => _handlePanUpdate(details, size),
          onPanEnd: (_) => setState(() => _draggingHandle = null),
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: size,
                painter: _SleepDialPainter(startAngle, sweepAngle),
              ),

              /// ไอคอนเตียง (Bedtime)
              Positioned(
                left: size.width / 2 + (size.width / 2 - 40) * cos(startAngle) - 18,
                top: size.height / 2 + (size.height / 2 - 40) * sin(startAngle) - 18,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: _draggingHandle == 'bed' ? Colors.deepPurple : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.bedtime,
                    color: Colors.deepPurpleAccent,
                    size: 28,
                  ),
                ),
              ),

              /// ไอคอนกระดิ่ง (Alarm)
              Positioned(
                left: size.width / 2 + (size.width / 2 - 40) * cos(startAngle + sweepAngle) - 18,
                top: size.height / 2 + (size.height / 2 - 40) * sin(startAngle + sweepAngle) - 18,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: _draggingHandle == 'alarm' ? Colors.pink.shade700 : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications,
                    color: Colors.pinkAccent,
                    size: 28,
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
    final radius = size.width / 2 - 40;

    /// วาดวงกลมพื้นหลัง
    final bgPaint = Paint()
      ..color = Colors.grey.shade900
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    /// วาดวงกลม track สีเทา
    final trackPaint = Paint()
      ..color = Colors.grey.shade800
      ..style = PaintingStyle.stroke
      ..strokeWidth = 35;
    canvas.drawCircle(center, radius, trackPaint);

    /// วาดส่วนของเวลานอน (สีม่วงไล่เฉดไปชมพู)
    final sleepPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.deepPurpleAccent,
          Colors.purpleAccent,
          Colors.pinkAccent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 35;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      sleepPaint,
    );

    /// วาดเครื่องหมายเวลาบนวงกลม (12, 3, 6, 9 นาฬิกา)
    _drawTimeMarkers(canvas, center, radius);
  }

  void _drawTimeMarkers(Canvas canvas, Offset center, double radius) {
    final markerPaint = Paint()
      ..color = Colors.white30
      ..strokeWidth = 2;

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    final markers = [
      {'angle': -pi / 2, 'label': '12'},
      {'angle': 0.0, 'label': '3'},
      {'angle': pi / 2, 'label': '6'},
      {'angle': pi, 'label': '9'},
    ];

    for (var marker in markers) {
      final angle = marker['angle'] as double;
      final label = marker['label'] as String;
      
      // วาดเส้นเครื่องหมาย
      final startPoint = Offset(
        center.dx + (radius + 5) * cos(angle),
        center.dy + (radius + 5) * sin(angle),
      );
      final endPoint = Offset(
        center.dx + (radius + 15) * cos(angle),
        center.dy + (radius + 15) * sin(angle),
      );
      canvas.drawLine(startPoint, endPoint, markerPaint);

      // วาดตัวเลข
      textPainter.text = TextSpan(
        text: label,
        style: TextStyle(
          color: Colors.white54,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      );
      textPainter.layout();
      
      final textOffset = Offset(
        center.dx + (radius + 30) * cos(angle) - textPainter.width / 2,
        center.dy + (radius + 30) * sin(angle) - textPainter.height / 2,
      );
      textPainter.paint(canvas, textOffset);
    }
  }

  @override
  bool shouldRepaint(covariant _SleepDialPainter oldDelegate) {
    return oldDelegate.startAngle != startAngle || oldDelegate.sweepAngle != sweepAngle;
  }
}