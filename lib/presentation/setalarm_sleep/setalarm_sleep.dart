import 'package:flutter/material.dart';
import 'dart:math';

import '../../widgets/app_background.dart';
import '../../data/db_provider.dart';

/// หน้าจอ "ตั้งเป้าหมายการนอน" — แทนที่ Add Alarm เดิม
class AddAlarmPage extends StatefulWidget {
  @override
  _AddAlarmPageState createState() => _AddAlarmPageState();
}

class _AddAlarmPageState extends State<AddAlarmPage> {
  /// เวลานอน (Bedtime)
  TimeOfDay bedTime = TimeOfDay(hour: 22, minute: 0);

  /// เวลาตื่น (Alarm)
  TimeOfDay alarmTime = TimeOfDay(hour: 6, minute: 30);

  /// วันที่ที่เลือก (ค่าเริ่มต้นเป็นวันที่ปัจจุบัน)
  DateTime selectedDate = DateTime.now();

  /// เก็บค่าเดิมก่อนแก้ไข (เพื่อให้ Cancel คืนค่าได้)
  late TimeOfDay _origBedTime;
  late TimeOfDay _origAlarmTime;
  late DateTime _origSelectedDate;

  /// สถานะโหมดแก้ไข
  bool _isEditing = false;

  /// เกณฑ์ (นาที) ว่าถือว่า "ใกล้ถึงเวลานอน"
  final int _nearBedThresholdMinutes = 30;

  @override
  void initState() {
    super.initState();
    _origBedTime = bedTime;
    _origAlarmTime = alarmTime;
    _origSelectedDate = selectedDate;
  }

  /// ฟังก์ชันแปลง TimeOfDay เป็น String รูปแบบ 12 ชั่วโมง
  static String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'am' : 'pm';
    return '$hour:$minute$period';
  }

  /// ฟังก์ชันแปลงวันที่เป็นรูปแบบอ่านง่าย (เช่น 15 ม.ค. 2025)
  String _formatDateReadable(DateTime d) {
    const monthNames = [
      'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
      'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'
    ];
    return '${d.day} ${monthNames[d.month - 1]} ${d.year}';
  }

  /// คำนวณช่วงเวลานอน (Bedtime → Alarm)
  String getSleepDuration() {
    final bedMinutes = bedTime.hour * 60 + bedTime.minute;
    final alarmMinutes = alarmTime.hour * 60 + alarmTime.minute;
    int diff = alarmMinutes - bedMinutes;
    if (diff <= 0) diff += 24 * 60;
    final hours = diff ~/ 60;
    final minutes = diff % 60;
    return '${hours}h ${minutes}m';
  }

  /// คำนวณเวลาที่เหลือจนถึง Bedtime
  int getMinutesUntilBedtime() {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final bedMinutes = bedTime.hour * 60 + bedTime.minute;
    int diff = bedMinutes - currentMinutes;
    if (diff < 0) diff += 24 * 60;
    return diff;
  }

  String getTimeUntilBedtime() {
    final diff = getMinutesUntilBedtime();
    final hours = diff ~/ 60;
    final minutes = diff % 60;
    if (hours == 0) {
      return '$minutes นาที';
    }
    return '$hours ชั่วโมง $minutes นาที';
  }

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

  void onDateChanged(DateTime newDate) {
    setState(() {
      selectedDate = newDate;
    });
  }

  void onBedTimeChanged(TimeOfDay newTime) {
    setState(() {
      bedTime = newTime;
    });
  }

  void onAlarmTimeChanged(TimeOfDay newTime) {
    setState(() {
      alarmTime = newTime;
    });
  }

  void _enterEditMode() {
    _origBedTime = bedTime;
    _origAlarmTime = alarmTime;
    _origSelectedDate = selectedDate;
    setState(() {
      _isEditing = true;
    });
  }

  void _cancelEdit() {
    setState(() {
      bedTime = _origBedTime;
      alarmTime = _origAlarmTime;
      selectedDate = _origSelectedDate;
      _isEditing = false;
    });
  }

  Future<void> _confirmAndSave() async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('ยืนยันเป้าหมายการนอน'),
      content: Text(
        'คุณตั้งเป้าหมายจะนอน ${_formatTime(bedTime)} ถึง ${_formatTime(alarmTime)}\n'
        'ในวันที่ ${_formatDateReadable(selectedDate)}\n\n'
        'ต้องการบันทึกเป้าหมายนี้ใช่หรือไม่?',
      ),
      actions: [
        TextButton(
          child: const Text('ยกเลิก'),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurpleAccent),
          child: const Text('บันทึกเป้าหมาย'),
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    try {
      // === 1. แปลงข้อมูลให้เป็นรูปแบบที่ฐานข้อมูลต้องการ ===
      final startDateTime = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        bedTime.hour,
        bedTime.minute,
      );

      // คำนวณเวลาตื่น (ถ้า alarmTime < bedTime → เป็นวันถัดไป)
      DateTime endDateTime = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        alarmTime.hour,
        alarmTime.minute,
      );

      if (endDateTime.isBefore(startDateTime)) {
        endDateTime = endDateTime.add(const Duration(days: 1));
      }

      final durationMinutes = endDateTime.difference(startDateTime).inMinutes;

      // === 2. สร้าง record สำหรับบันทึกลง sleep_sessions ===
      final sleepSession = {
        'id': DBProvider.instance.newId(),
        'user_id': 'default_user', // หรือใช้ user ID จริงถ้ามีระบบ login
        'start_ts': startDateTime.toUtc().toIso8601String(),
        'end_ts': endDateTime.toUtc().toIso8601String(),
        'duration_minutes': durationMinutes,
        'source': 'manual_goal', // ระบุว่าเป็นเป้าหมายที่ตั้งเอง
        'notes': 'เป้าหมายการนอน',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      // === 3. บันทึกลงฐานข้อมูล ===
      final sessionId = await DBProvider.instance.insertSleepSession(sleepSession);

      // === 4. แสดงผลสำเร็จ + ปิดหน้า ===
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('บันทึกเป้าหมายการนอนเรียบร้อย! (ID: $sessionId)')),
        );
      }

      // ส่งข้อมูลกลับไปยังหน้าก่อน (ถ้ายังต้องการ)
      Navigator.pop(context, {
        'bedTime': bedTime,
        'alarmTime': alarmTime,
        'date': selectedDate,
        'sleepDuration': getSleepDuration(),
        'sessionId': sessionId,
      });

    } catch (e) {
      // จัดการ error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('บันทึกไม่สำเร็จ: $e')),
        );
      }
      // ไม่ปิดหน้า ให้ผู้ใช้ลองใหม่
    }
  } else {
    setState(() {
      _isEditing = true;
    });
  }
}

  @override
  Widget build(BuildContext context) {
    final minutesUntilBed = getMinutesUntilBedtime();
    final isNearBed = minutesUntilBed <= _nearBedThresholdMinutes;

    return AppBackground(
      blurAmount: 20.0,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: const Text('ตั้งเป้าหมายการนอน'), // เปลี่ยนชื่อ
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 12),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: _isEditing ? pickBedTime : null,
                        child: Column(
                          children: [
                            Icon(Icons.bedtime,
                                color: _isEditing ? Colors.deepPurpleAccent : Colors.white54,
                                size: 28),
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
                      InkWell(
                        onTap: _isEditing ? pickAlarmTime : null,
                        child: Column(
                          children: [
                            Icon(Icons.notifications,
                                color: _isEditing ? Colors.pinkAccent : Colors.white54, size: 28),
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

                const SizedBox(height: 16),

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
                          editable: _isEditing,
                          onRequestPickBedTime: _isEditing ? pickBedTime : null,
                          onRequestPickAlarmTime: _isEditing ? pickAlarmTime : null,
                        ),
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

                const SizedBox(height: 12),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: _isEditing
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[800]),
                              icon: const Icon(Icons.close),
                              label: const Text('ยกเลิก'),
                              onPressed: _cancelEdit,
                            ),
                            const SizedBox(width: 16),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurpleAccent),
                              icon: const Icon(Icons.check),
                              label: const Text('บันทึกเป้าหมาย'),
                              onPressed: _confirmAndSave,
                            ),
                          ],
                        )
                      : ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                          icon: const Icon(Icons.edit),
                          label: const Text('แก้ไขเป้าหมาย'),
                          onPressed: _enterEditMode,
                        ),
                ),

                const SizedBox(height: 24),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: DateSelector(
                    initialDate: selectedDate,
                    onDateChanged: (d) {
                      if (_isEditing) {
                        onDateChanged(d);
                      }
                    },
                  ),
                ),

                const SizedBox(height: 24),

                /// ปรับหัวข้อให้ชัดว่าเป็น "เป้าหมาย"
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
                          Icon(Icons.flag, color: Colors.blueAccent, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'เป้าหมายการนอน',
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
                            'เหลือเวลาจนถึงเวลานอน',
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

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SleepTrackerPanel(
                    bedTime: bedTime,
                    isNearBed: isNearBed,
                    minutesUntilBed: minutesUntilBed,
                    onOpenEarly: () {},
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
}

// =============== วิดเจ็ตที่เหลือ (เหมือนเดิม แต่รวมไว้ให้ครบไฟล์) ===============

class DateSelector extends StatefulWidget {
  final DateTime initialDate;
  final ValueChanged<DateTime> onDateChanged;

  const DateSelector({
    Key? key,
    required this.initialDate,
    required this.onDateChanged,
  }) : super(key: key);

  @override
  State<DateSelector> createState() => _DateSelectorState();
}

class _DateSelectorState extends State<DateSelector> {
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialDate;
  }

  String _formatDateReadable(DateTime d) {
    const monthNames = [
      'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
      'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'
    ];
    return '${d.day} ${monthNames[d.month - 1]} ${d.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selected,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: Colors.deepPurpleAccent,
            onPrimary: Colors.white,
            onSurface: Colors.black87,
          ),
        ),
        child: child ?? Container(),
      ),
    );

    if (picked != null) {
      setState(() {
        _selected = picked;
      });
      widget.onDateChanged(_selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _pickDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, color: Colors.white70),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'วันที่',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatDateReadable(_selected),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.keyboard_arrow_down, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}

class SleepDial extends StatefulWidget {
  final TimeOfDay bedTime;
  final TimeOfDay alarmTime;
  final Function(TimeOfDay) onBedTimeChanged;
  final Function(TimeOfDay) onAlarmTimeChanged;
  final bool editable;
  final VoidCallback? onRequestPickBedTime;
  final VoidCallback? onRequestPickAlarmTime;

  const SleepDial({
    Key? key,
    required this.bedTime,
    required this.alarmTime,
    required this.onBedTimeChanged,
    required this.onAlarmTimeChanged,
    this.editable = false,
    this.onRequestPickBedTime,
    this.onRequestPickAlarmTime,
  }) : super(key: key);

  @override
  State<SleepDial> createState() => _SleepDialState();
}

class _SleepDialState extends State<SleepDial> {
  String? _draggingHandle;

  int _timeToMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  TimeOfDay _minutesToTime(int minutes) {
    minutes = minutes % (24 * 60);
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  void _handlePanUpdate(DragUpdateDetails details, Size size) {
    if (!widget.editable) return;
    if (_draggingHandle == null) return;

    final center = Offset(size.width / 2, size.height / 2);
    final position = details.localPosition - center;
    double angle = atan2(position.dy, position.dx);
    angle = angle + pi / 2;
    if (angle < 0) angle += 2 * pi;

    int minutes = ((angle / (2 * pi)) * 24 * 60).round();
    minutes = (minutes / 15).round() * 15;
    final newTime = _minutesToTime(minutes);

    if (_draggingHandle == 'bed') {
      widget.onBedTimeChanged(newTime);
    } else if (_draggingHandle == 'alarm') {
      widget.onAlarmTimeChanged(newTime);
    }
  }

  void _handlePanStart(DragStartDetails details, Size size, double bedAngle, double alarmAngle) {
    if (!widget.editable) return;

    final center = Offset(size.width / 2, size.height / 2);
    final position = details.localPosition - center;
    double angle = atan2(position.dy, position.dx);

    double bedDiff = (angle - bedAngle).abs();
    if (bedDiff > pi) bedDiff = 2 * pi - bedDiff;
    double alarmDiff = (angle - alarmAngle).abs();
    if (alarmDiff > pi) alarmDiff = 2 * pi - alarmDiff;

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
              Positioned(
                left: size.width / 2 + (size.width / 2 - 40) * cos(startAngle) - 18,
                top: size.height / 2 + (size.height / 2 - 40) * sin(startAngle) - 18,
                child: GestureDetector(
                  onTap: widget.editable ? widget.onRequestPickBedTime : null,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _draggingHandle == 'bed' ? Colors.deepPurple : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.bedtime,
                      color: widget.editable ? Colors.deepPurpleAccent : Colors.white54,
                      size: 28,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: size.width / 2 + (size.width / 2 - 40) * cos(startAngle + sweepAngle) - 18,
                top: size.height / 2 + (size.height / 2 - 40) * sin(startAngle + sweepAngle) - 18,
                child: GestureDetector(
                  onTap: widget.editable ? widget.onRequestPickAlarmTime : null,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _draggingHandle == 'alarm' ? Colors.pink.shade700 : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.notifications,
                      color: widget.editable ? Colors.pinkAccent : Colors.white54,
                      size: 28,
                    ),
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

    final bgPaint = Paint()
      ..color = Colors.grey.shade900
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    final trackPaint = Paint()
      ..color = Colors.grey.shade800
      ..style = PaintingStyle.stroke
      ..strokeWidth = 35;
    canvas.drawCircle(center, radius, trackPaint);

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

      final startPoint = Offset(
        center.dx + (radius + 5) * cos(angle),
        center.dy + (radius + 5) * sin(angle),
      );
      final endPoint = Offset(
        center.dx + (radius + 15) * cos(angle),
        center.dy + (radius + 15) * sin(angle),
      );
      canvas.drawLine(startPoint, endPoint, markerPaint);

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

class SleepTrackerPanel extends StatefulWidget {
  final TimeOfDay bedTime;
  final bool isNearBed;
  final int minutesUntilBed;
  final VoidCallback? onOpenEarly;

  const SleepTrackerPanel({
    Key? key,
    required this.bedTime,
    required this.isNearBed,
    required this.minutesUntilBed,
    this.onOpenEarly,
  }) : super(key: key);

  @override
  State<SleepTrackerPanel> createState() => _SleepTrackerPanelState();
}

class _SleepTrackerPanelState extends State<SleepTrackerPanel> with SingleTickerProviderStateMixin {
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _expanded = widget.isNearBed;
  }

  @override
  void didUpdateWidget(covariant SleepTrackerPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isNearBed != oldWidget.isNearBed) {
      setState(() {
        _expanded = widget.isNearBed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: _expanded ? _buildExpanded(context) : _buildCollapsed(context),
    );
  }

  Widget _buildCollapsed(BuildContext context) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _expanded = true;
        });
        if (widget.onOpenEarly != null) widget.onOpenEarly!();
      },
      child: Container(
        key: const ValueKey('collapsed'),
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            Icon(Icons.nightlight_round, color: Colors.white70),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sleep Tracker',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(
                    widget.isNearBed
                        ? 'พร้อมแล้ว — เหลือ ${widget.minutesUntilBed} นาที'
                        : 'ใกล้ถึงเวลานอนอีก ${widget.minutesUntilBed} นาที',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.keyboard_arrow_up, color: Colors.white70),
          ],
        ),
      ),
    );
  }

  Widget _buildExpanded(BuildContext context) {
    return Container(
      key: const ValueKey('expanded'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.nightlight_round, color: Colors.white70),
              const SizedBox(width: 10),
              const Text('Sleep Tracker',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('เวลาเข้านอน ${_formatTime(widget.bedTime)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white70),
                onPressed: () {
                  setState(() {
                    _expanded = false;
                  });
                },
              )
            ],
          ),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _smallStat('คาดว่าจะนอน', '7h 30m'),
              _smallStat('คุณภาพ', 'ดี'),
              _smallStat('ตื่นแล้ว', '1 ครั้ง'),
            ],
          ),

          const SizedBox(height: 12),

          SizedBox(
            height: 120,
            child: Card(
              color: Colors.black26,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: CustomPaint(
                  painter: _MockSleepChartPainter(),
                  child: Container(),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            height: 80,
            child: Row(
              children: [
                Expanded(child: _smallBar('หลับลึก', 0.5)),
                const SizedBox(width: 8),
                Expanded(child: _smallBar('หลับตื้น', 0.3)),
                const SizedBox(width: 8),
                Expanded(child: _smallBar('ตื่น', 0.2)),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.white12),
                    backgroundColor: Colors.transparent,
                  ),
                  icon: const Icon(Icons.share, color: Colors.white70),
                  label: const Text('แชร์สรุป', style: TextStyle(color: Colors.white70)),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('แชร์ (ยังเป็น mock)')),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurpleAccent),
                icon: const Icon(Icons.check),
                label: const Text('เริ่มติดตาม'),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('เริ่มติดตาม (mock)')),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _smallStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _smallBar(String label, double ratio) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 6),
        Expanded(
          child: LayoutBuilder(builder: (context, constraints) {
            final totalHeight = constraints.maxHeight;
            final filled = totalHeight * ratio;
            return Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                Container(
                  width: double.infinity,
                  height: filled,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.deepPurpleAccent.withOpacity(0.8), Colors.pinkAccent.withOpacity(0.8)],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            );
          }),
        ),
      ],
    );
  }

  static String _formatTime(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'am' : 'pm';
    return '$hour:$minute$period';
  }
}

class _MockSleepChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintBg = Paint()..color = Colors.transparent;
    canvas.drawRect(Offset.zero & size, paintBg);

    final path = Path();
    final points = 40;
    for (int i = 0; i < points; i++) {
      final x = (i / (points - 1)) * size.width;
      final y = size.height * (0.4 + 0.5 * sin(i / points * pi * 2) * 0.5);
      if (i == 0) path.moveTo(x, y);
      else path.lineTo(x, y);
    }

    final paintLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..shader = LinearGradient(colors: [Colors.deepPurpleAccent, Colors.pinkAccent])
          .createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(path, paintLine);

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    final paintFill = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        colors: [Colors.deepPurpleAccent.withOpacity(0.12), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, paintFill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}