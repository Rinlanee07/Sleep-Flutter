// lib/presentation/sleep_goals/edit_schedule_page.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'dart:math';

import '../../data/db_helper.dart';
import '../../widgets/app_background.dart';

/// หน้าแก้ไขตารางการนอนแยกแต่ละวัน (7 วัน)
/// รับ goalId และแสดงตารางทั้ง 7 วัน ให้แก้ไขแยกกันได้
class EditSchedulePage extends StatefulWidget {
  final int goalId;

  const EditSchedulePage({Key? key, required this.goalId}) : super(key: key);

  @override
  State<EditSchedulePage> createState() => _EditSchedulePageState();
}

class _EditSchedulePageState extends State<EditSchedulePage> {
  final DatabaseHelper _db = DatabaseHelper();

  bool _loading = true;
  List<Map<String, dynamic>> _schedules = [];
  int _selectedWeekday = DateTime.now().weekday; // วันที่เลือก (1-7)

  // ชื่อวันภาษาไทย
  static const List<String> _weekdayNames = [
    'จันทร์',
    'อังคาร',
    'พุธ',
    'พฤหัสบดี',
    'ศุกร์',
    'เสาร์',
    'อาทิตย์',
  ];

  // ชื่อวันแบบย่อ
  static const List<String> _weekdayShortNames = [
    'จ',
    'อ',
    'พ',
    'พฤ',
    'ศ',
    'ส',
    'อา',
  ];

  @override
  void initState() {
    super.initState();
    _loadSchedules();
  }

  Future<void> _loadSchedules() async {
    try {
      setState(() => _loading = true);

      final schedules = await _db.getSchedulesForGoal(widget.goalId);

      // ถ้ายังไม่มี schedules ให้สร้างค่าเริ่มต้น 7 วัน
      if (schedules.isEmpty) {
        await _createDefaultSchedules();
        final newSchedules = await _db.getSchedulesForGoal(widget.goalId);

        // สร้าง list ใหม่แล้วเรียงตาม weekday
        final sortedSchedules = List<Map<String, dynamic>>.from(newSchedules);
        sortedSchedules.sort((a, b) {
          final aWeekday = a['weekday'] as int? ?? 0;
          final bWeekday = b['weekday'] as int? ?? 0;
          return aWeekday.compareTo(bWeekday);
        });

        if (mounted) {
          setState(() {
            _schedules = sortedSchedules;
            _loading = false;
          });
        }
      } else {
        // สร้าง list ใหม่แล้วเรียงตาม weekday
        final sortedSchedules = List<Map<String, dynamic>>.from(schedules);
        sortedSchedules.sort((a, b) {
          final aWeekday = a['weekday'] as int? ?? 0;
          final bWeekday = b['weekday'] as int? ?? 0;
          return aWeekday.compareTo(bWeekday);
        });

        if (mounted) {
          setState(() {
            _schedules = sortedSchedules;
            _loading = false;
          });
        }
      }
    } catch (e) {
      print('Error loading schedules: $e');
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _createDefaultSchedules() async {
    for (int wd = 1; wd <= 7; wd++) {
      await _db.insertSchedule({
        'sleep_goal_id': widget.goalId,
        'weekday': wd,
        'bedtime': '22:30',
        'bedtime_minutes': _timeStringToMinutes('22:30'),
        'wakeup_time': '06:30',
        'wakeup_minutes': _timeStringToMinutes('06:30'),
        'target_duration_min': 480, // 8 ชั่วโมง
        'is_active': 1,
        'alarm_enabled': 1,
        'alarm_time': '06:30',
        'alarm_minutes': _timeStringToMinutes('06:30'),
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  static int _timeStringToMinutes(String hhmm) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return h * 60 + m;
  }

  // แก้ไขเวลาเข้านอน
  Future<void> _editBedtime(
    int scheduleId,
    int weekday,
    String currentBedtime,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _toTimeOfDay(currentBedtime),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          timePickerTheme: TimePickerThemeData(
            backgroundColor: Theme.of(ctx).colorScheme.surface,
            hourMinuteTextColor: Theme.of(ctx).colorScheme.onSurface,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      final formatted =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';

      // ดึงข้อมูล schedule ปัจจุบันเพื่อคำนวณ duration
      final schedules = await _db.getSchedulesForGoal(widget.goalId);
      final schedule = schedules.firstWhere(
        (s) => (s['id'] as int) == scheduleId,
        orElse: () => {},
      );

      if (schedule.isNotEmpty) {
        final wakeTime = schedule['wakeup_time'] as String?;
        int? newDuration;

        if (wakeTime != null) {
          final bedMinutes = _timeStringToMinutes(formatted);
          final wakeMinutes = _timeStringToMinutes(wakeTime);
          newDuration = wakeMinutes - bedMinutes;
          if (newDuration <= 0) newDuration += 24 * 60;
        }

        await _db.updateSchedule(scheduleId, {
          'bedtime': formatted,
          'bedtime_minutes': _timeStringToMinutes(formatted),
          if (newDuration != null) 'target_duration_min': newDuration,
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'อัปเดตเวลาเข้านอนวัน${_weekdayNames[weekday - 1]}เรียบร้อย',
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }

      await _loadSchedules();
    }
  }

  // แก้ไขเวลาตื่น
  Future<void> _editWakeTime(
    int scheduleId,
    int weekday,
    String currentWakeTime,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _toTimeOfDay(currentWakeTime),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          timePickerTheme: TimePickerThemeData(
            backgroundColor: Theme.of(ctx).colorScheme.surface,
            hourMinuteTextColor: Theme.of(ctx).colorScheme.onSurface,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      final formatted =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';

      // ดึงข้อมูล schedule ปัจจุบันเพื่อคำนวณ duration
      final schedules = await _db.getSchedulesForGoal(widget.goalId);
      final schedule = schedules.firstWhere(
        (s) => (s['id'] as int) == scheduleId,
        orElse: () => {},
      );

      if (schedule.isNotEmpty) {
        final bedtime = schedule['bedtime'] as String?;
        int? newDuration;

        if (bedtime != null) {
          final bedMinutes = _timeStringToMinutes(bedtime);
          final wakeMinutes = _timeStringToMinutes(formatted);
          newDuration = wakeMinutes - bedMinutes;
          if (newDuration <= 0) newDuration += 24 * 60;
        }

        await _db.updateSchedule(scheduleId, {
          'wakeup_time': formatted,
          'wakeup_minutes': _timeStringToMinutes(formatted),
          'alarm_time': formatted,
          'alarm_minutes': _timeStringToMinutes(formatted),
          if (newDuration != null) 'target_duration_min': newDuration,
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'อัปเดตเวลาตื่นวัน${_weekdayNames[weekday - 1]}เรียบร้อย',
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }

      await _loadSchedules();
    }
  }

  // แก้ไขระยะเวลาการนอน
  Future<void> _editDuration(
    int scheduleId,
    int weekday,
    int currentDuration,
  ) async {
    final options = [6, 7, 8, 9, 10];

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: EdgeInsets.all(4.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'เลือกระยะเวลาการนอน (${_weekdayNames[weekday - 1]})',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 2.h),
              ...options
                  .map(
                    (h) => ListTile(
                      title: Text('$h ชั่วโมง'),
                      trailing: (currentDuration == h * 60)
                          ? Icon(
                              Icons.check,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      onTap: () async {
                        Navigator.pop(context);
                        await _db.updateSchedule(scheduleId, {
                          'target_duration_min': h * 60,
                        });

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'อัปเดตระยะเวลาวัน${_weekdayNames[weekday - 1]}เป็น $h ชั่วโมง',
                              ),
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primary,
                            ),
                          );
                        }

                        await _loadSchedules();
                      },
                    ),
                  )
                  .toList(),
            ],
          ),
        );
      },
    );
  }

  TimeOfDay _toTimeOfDay(String hhmm) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return TimeOfDay(hour: h, minute: m);
  }

  // คัดลอกตารางจากวันหนึ่งไปยังวันอื่น
  Future<void> _copySchedule(int fromWeekday) async {
    final fromSchedule = _schedules.firstWhere(
      (s) => (s['weekday'] as int) == fromWeekday,
      orElse: () => {},
    );

    if (fromSchedule.isEmpty) return;

    final selectedDays = await showDialog<List<int>>(
      context: context,
      builder: (ctx) => _CopyScheduleDialog(
        fromWeekday: fromWeekday,
        weekdayNames: _weekdayNames,
      ),
    );

    if (selectedDays == null || selectedDays.isEmpty) return;

    // คัดลอกค่าไปยังวันที่เลือก
    for (final toWeekday in selectedDays) {
      final toSchedule = _schedules.firstWhere(
        (s) => (s['weekday'] as int) == toWeekday,
        orElse: () => {},
      );

      if (toSchedule.isNotEmpty) {
        await _db.updateSchedule(toSchedule['id'] as int, {
          'bedtime': fromSchedule['bedtime'],
          'bedtime_minutes': fromSchedule['bedtime_minutes'],
          'wakeup_time': fromSchedule['wakeup_time'],
          'wakeup_minutes': fromSchedule['wakeup_minutes'],
          'target_duration_min': fromSchedule['target_duration_min'],
          'alarm_time': fromSchedule['alarm_time'],
          'alarm_minutes': fromSchedule['alarm_minutes'],
        });
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('คัดลอกตารางเรียบร้อย (${selectedDays.length} วัน)'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
    }

    await _loadSchedules();
  }

  // คำนวณเวลาที่เหลือจนถึง Bedtime หรือ Wake time ของวันที่เลือก
  Map<String, dynamic> _getTimeUntilBedtime() {
    if (_schedules.isEmpty) {
      return {
        'time': '0 ชั่วโมง 0 นาที',
        'label': 'กว่าจะถึงเวลานอน',
        'isSleeping': false,
      };
    }

    final schedule = _schedules.firstWhere(
      (s) => (s['weekday'] as int) == _selectedWeekday,
      orElse: () => {},
    );

    if (schedule.isEmpty) {
      return {
        'time': '0 ชั่วโมง 0 นาที',
        'label': 'กว่าจะถึงเวลานอน',
        'isSleeping': false,
      };
    }

    final bedtime = schedule['bedtime'] as String? ?? '22:30';
    final wakeTime = schedule['wakeup_time'] as String? ?? '06:30';

    final bedParts = bedtime.split(':');
    final bedHour = int.tryParse(bedParts[0]) ?? 22;
    final bedMinute = int.tryParse(bedParts[1]) ?? 30;

    final wakeParts = wakeTime.split(':');
    final wakeHour = int.tryParse(wakeParts[0]) ?? 6;
    final wakeMinute = int.tryParse(wakeParts[1]) ?? 30;

    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final bedMinutes = bedHour * 60 + bedMinute;
    final wakeMinutes = wakeHour * 60 + wakeMinute;

    // ตรวจสอบว่าอยู่ในช่วงเวลานอนหรือไม่
    bool isSleeping = false;
    int diff = 0;

    if (bedMinutes < wakeMinutes) {
      // กรณีไม่ข้ามวัน เช่น นอน 10:00 ตื่น 18:00
      isSleeping = currentMinutes >= bedMinutes && currentMinutes < wakeMinutes;
    } else {
      // กรณีข้ามวัน เช่น นอน 22:00 ตื่น 06:00
      isSleeping = currentMinutes >= bedMinutes || currentMinutes < wakeMinutes;
    }

    if (isSleeping) {
      // คำนวณเวลาจนกว่าจะตื่น
      diff = wakeMinutes - currentMinutes;
      if (diff <= 0) diff += 24 * 60;

      final hours = diff ~/ 60;
      final minutes = diff % 60;

      return {
        'time': '$hours ชั่วโมง $minutes นาที',
        'label': 'จะถึงเวลาตื่น',
        'isSleeping': true,
      };
    } else {
      // คำนวณเวลาจนกว่าจะนอน
      diff = bedMinutes - currentMinutes;
      if (diff < 0) diff += 24 * 60;

      final hours = diff ~/ 60;
      final minutes = diff % 60;

      return {
        'time': '$hours ชั่วโมง $minutes นาที',
        'label': 'กว่าจะถึงเวลานอน',
        'isSleeping': false,
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('แก้ไขตารางการนอน'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: BackButton(color: Colors.white),
        ),
        body: AppBackground(
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    // หา schedule ของวันที่เลือก
    final selectedSchedule = _schedules.firstWhere(
      (s) => (s['weekday'] as int) == _selectedWeekday,
      orElse: () => {},
    );

    if (selectedSchedule.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('แก้ไขตารางการนอน'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: BackButton(color: Colors.white),
        ),
        body: AppBackground(
          child: const Center(
            child: Text('ไม่พบข้อมูล', style: TextStyle(color: Colors.white)),
          ),
        ),
      );
    }

    final scheduleId = selectedSchedule['id'] as int;
    final bedtime = selectedSchedule['bedtime'] as String? ?? '22:30';
    final wakeTime = selectedSchedule['wakeup_time'] as String? ?? '06:30';
    final duration = selectedSchedule['target_duration_min'] as int? ?? 480;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('แก้ไขตารางการนอน'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(color: Colors.white),
      ),
      body: AppBackground(
        child: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: 3.h),

              // วงกลมแสดงเวลานอนและเวลาตื่น
              Center(
                child: SizedBox(
                  width: 80.w,
                  height: 80.w,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      _SleepCircle(bedtime: bedtime, wakeTime: wakeTime),
                      // นับถอยหลังตรงกลาง
                      Builder(
                        builder: (context) {
                          final timeInfo = _getTimeUntilBedtime();
                          final isSleeping = timeInfo['isSleeping'] as bool;

                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isSleeping ? 'อีก' : 'เหลืออีก',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.sp,
                                ),
                              ),
                              SizedBox(height: 0.5.h),
                              Text(
                                timeInfo['time'] as String,
                                style: TextStyle(
                                  color: isSleeping
                                      ? Colors.orangeAccent
                                      : Colors.white,
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 0.5.h),
                              Text(
                                timeInfo['label'] as String,
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.sp,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 4.h),

              // วันต่างๆ เป็นวงกลม 7 อัน
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(7, (index) {
                    final weekday = index + 1;
                    final isSelected = weekday == _selectedWeekday;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedWeekday = weekday;
                        });
                      },
                      child: Container(
                        width: 11.w,
                        height: 11.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? Colors.blue
                              : Colors.white.withOpacity(0.2),
                          border: Border.all(
                            color: isSelected
                                ? Colors.blue
                                : Colors.white.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            _weekdayShortNames[index],
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.white70,
                              fontSize: 11.sp,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              SizedBox(height: 4.h),

              // ข้อมูลเวลานอน เวลาตื่น และจำนวนชั่วโมง
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 6.w),
                child: Container(
                  padding: EdgeInsets.all(4.w),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: Column(
                    children: [
                      // ชื่อวัน
                      Text(
                        _weekdayNames[_selectedWeekday - 1],
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2.h),

                      // เวลาเริ่มนอน
                      _InfoRow(
                        icon: Icons.bedtime,
                        iconColor: Colors.deepPurpleAccent,
                        label: 'เวลาเริ่มนอน',
                        value: bedtime,
                        isEditable: true,
                        onTap: () =>
                            _editBedtime(scheduleId, _selectedWeekday, bedtime),
                      ),
                      SizedBox(height: 2.h),

                      // เวลาตื่น
                      _InfoRow(
                        icon: Icons.alarm,
                        iconColor: Colors.pinkAccent,
                        label: 'เวลาตื่น',
                        value: wakeTime,
                        isEditable: true,
                        onTap: () => _editWakeTime(
                          scheduleId,
                          _selectedWeekday,
                          wakeTime,
                        ),
                      ),
                      SizedBox(height: 2.h),

                      // จำนวนชั่วโมง
                      _InfoRow(
                        icon: Icons.timelapse,
                        iconColor: Colors.blueAccent,
                        label: 'จำนวนชั่วโมง',
                        value: '${(duration / 60).toStringAsFixed(1)} ชั่วโมง',
                        isEditable: true,
                        onTap: () => _editDuration(
                          scheduleId,
                          _selectedWeekday,
                          duration,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 2.h),

              // ปุ่มคัดลอกตาราง
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 6.w),
                child: ElevatedButton.icon(
                  onPressed: () => _copySchedule(_selectedWeekday),
                  icon: const Icon(Icons.copy),
                  label: const Text('คัดลอกตารางไปวันอื่น'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 6.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              SizedBox(height: 3.h),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget สำหรับแสดงข้อมูลแต่ละแถว
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final bool isEditable;
  final VoidCallback? onTap;

  const _InfoRow({
    Key? key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.isEditable = false,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final content = Padding(
      padding: EdgeInsets.symmetric(vertical: 1.h),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 20.sp),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12.sp, color: Colors.white70),
                ),
                SizedBox(height: 0.3.h),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          if (isEditable) Icon(Icons.chevron_right, color: Colors.white70),
        ],
      ),
    );

    if (isEditable && onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: content,
      );
    }

    return content;
  }
}

// Widget วงกลมแสดงเวลานอนและเวลาตื่น (แสดงผลอย่างเดียว)
class _SleepCircle extends StatelessWidget {
  final String bedtime;
  final String wakeTime;

  const _SleepCircle({Key? key, required this.bedtime, required this.wakeTime})
    : super(key: key);

  int _timeToMinutes(String time) {
    final parts = time.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return h * 60 + m;
  }

  @override
  Widget build(BuildContext context) {
    final bedMinutes = _timeToMinutes(bedtime);
    final wakeMinutes = _timeToMinutes(wakeTime);
    int sleepDuration = wakeMinutes - bedMinutes;
    if (sleepDuration <= 0) sleepDuration += 24 * 60;

    double startAngle = ((bedMinutes / (24 * 60)) * 2 * pi) - pi / 2;
    double sweepAngle = (sleepDuration / (24 * 60)) * 2 * pi;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);

        return Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: size,
              painter: _SleepCirclePainter(startAngle, sweepAngle),
            ),
            // ไอคอนเวลานอน
            Positioned(
              left:
                  size.width / 2 + (size.width / 2 - 40) * cos(startAngle) - 18,
              top:
                  size.height / 2 +
                  (size.height / 2 - 40) * sin(startAngle) -
                  18,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Colors.deepPurpleAccent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bedtime, color: Colors.white, size: 24),
              ),
            ),
            // ไอคอนเวลาตื่น
            Positioned(
              left:
                  size.width / 2 +
                  (size.width / 2 - 40) * cos(startAngle + sweepAngle) -
                  18,
              top:
                  size.height / 2 +
                  (size.height / 2 - 40) * sin(startAngle + sweepAngle) -
                  18,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Colors.pinkAccent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.alarm, color: Colors.white, size: 24),
              ),
            ),
          ],
        );
      },
    );
  }
}

// Painter สำหรับวาดวงกลม
class _SleepCirclePainter extends CustomPainter {
  final double startAngle;
  final double sweepAngle;

  _SleepCirclePainter(this.startAngle, this.sweepAngle);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 40;

    // พื้นหลังวงกลม
    final bgPaint = Paint()
      ..color = Colors.grey.shade900.withOpacity(0.3)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    // เส้นพื้นหลัง
    final trackPaint = Paint()
      ..color = Colors.grey.shade700.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30;
    canvas.drawCircle(center, radius, trackPaint);

    // เส้นแสดงช่วงเวลานอน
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
      ..strokeWidth = 30;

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
      ..color = Colors.white.withOpacity(0.3)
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
          color: Colors.white.withOpacity(0.5),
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
  bool shouldRepaint(covariant _SleepCirclePainter oldDelegate) {
    return oldDelegate.startAngle != startAngle ||
        oldDelegate.sweepAngle != sweepAngle;
  }
}

// Dialog สำหรับเลือกวันที่จะคัดลอกไป
class _CopyScheduleDialog extends StatefulWidget {
  final int fromWeekday;
  final List<String> weekdayNames;

  const _CopyScheduleDialog({
    Key? key,
    required this.fromWeekday,
    required this.weekdayNames,
  }) : super(key: key);

  @override
  State<_CopyScheduleDialog> createState() => _CopyScheduleDialogState();
}

class _CopyScheduleDialogState extends State<_CopyScheduleDialog> {
  final Set<int> _selectedDays = {};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'คัดลอกตารางวัน${widget.weekdayNames[widget.fromWeekday - 1]}',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(7, (index) {
            final weekday = index + 1;
            if (weekday == widget.fromWeekday) return const SizedBox.shrink();

            return CheckboxListTile(
              title: Text(widget.weekdayNames[index]),
              value: _selectedDays.contains(weekday),
              onChanged: (checked) {
                setState(() {
                  if (checked == true) {
                    _selectedDays.add(weekday);
                  } else {
                    _selectedDays.remove(weekday);
                  }
                });
              },
            );
          }),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก'),
        ),
        ElevatedButton(
          onPressed: _selectedDays.isEmpty
              ? null
              : () => Navigator.pop(context, _selectedDays.toList()),
          child: const Text('คัดลอก'),
        ),
      ],
    );
  }
}
