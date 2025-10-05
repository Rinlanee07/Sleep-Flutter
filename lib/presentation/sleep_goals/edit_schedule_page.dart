// lib/presentation/sleep_goals/edit_schedule_page.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../data/db_helper.dart';
import 'widgets/daily_schedule_card.dart';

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
  
  // ชื่อวันภาษาไทย
  static const List<String> _weekdayNames = [
    'จันทร์', 'อังคาร', 'พุธ', 'พฤหัสบดี', 'ศุกร์', 'เสาร์', 'อาทิตย์'
  ];

  @override
  void initState() {
    super.initState();
    _loadSchedules();
  }

  Future<void> _loadSchedules() async {
    setState(() => _loading = true);
    
    final schedules = await _db.getSchedulesForGoal(widget.goalId);
    
    // ถ้ายังไม่มี schedules ให้สร้างค่าเริ่มต้น 7 วัน
    if (schedules.isEmpty) {
      await _createDefaultSchedules();
      final newSchedules = await _db.getSchedulesForGoal(widget.goalId);
      setState(() {
        _schedules = newSchedules;
        _loading = false;
      });
    } else {
      // เรียงตาม weekday
      schedules.sort((a, b) => (a['weekday'] as int).compareTo(b['weekday'] as int));
      setState(() {
        _schedules = schedules;
        _loading = false;
      });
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
  Future<void> _editBedtime(int scheduleId, int weekday, String currentBedtime) async {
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
      final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      await _db.updateSchedule(scheduleId, {
        'bedtime': formatted,
        'bedtime_minutes': _timeStringToMinutes(formatted),
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('อัปเดตเวลาเข้านอนวัน${_weekdayNames[weekday - 1]}เรียบร้อย'),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
      
      await _loadSchedules();
    }
  }

  // แก้ไขเวลาตื่น
  Future<void> _editWakeTime(int scheduleId, int weekday, String currentWakeTime) async {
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
      final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      await _db.updateSchedule(scheduleId, {
        'wakeup_time': formatted,
        'wakeup_minutes': _timeStringToMinutes(formatted),
        'alarm_time': formatted, // อัปเดต alarm ด้วย
        'alarm_minutes': _timeStringToMinutes(formatted),
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('อัปเดตเวลาตื่นวัน${_weekdayNames[weekday - 1]}เรียบร้อย'),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
      
      await _loadSchedules();
    }
  }

  // แก้ไขระยะเวลาการนอน
  Future<void> _editDuration(int scheduleId, int weekday, int currentDuration) async {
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
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 2.h),
              ...options.map((h) => ListTile(
                title: Text('$h ชั่วโมง'),
                trailing: (currentDuration == h * 60)
                    ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () async {
                  Navigator.pop(context);
                  await _db.updateSchedule(scheduleId, {
                    'target_duration_min': h * 60,
                  });
                  
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('อัปเดตระยะเวลาวัน${_weekdayNames[weekday - 1]}เป็น $h ชั่วโมง'),
                        backgroundColor: Theme.of(context).colorScheme.primary,
                      ),
                    );
                  }
                  
                  await _loadSchedules();
                },
              )).toList(),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('แก้ไขตารางการนอน'),
        leading: BackButton(color: theme.colorScheme.onSurface),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: EdgeInsets.all(4.w),
              itemCount: _schedules.length,
              itemBuilder: (context, index) {
                final schedule = _schedules[index];
                final weekday = schedule['weekday'] as int;
                final scheduleId = schedule['id'] as int;
                final bedtime = schedule['bedtime'] as String? ?? '22:30';
                final wakeTime = schedule['wakeup_time'] as String? ?? '06:30';
                final duration = schedule['target_duration_min'] as int? ?? 480;

                return Padding(
                  padding: EdgeInsets.only(bottom: 2.h),
                  child: DailyScheduleCard(
                    weekdayName: _weekdayNames[weekday - 1],
                    bedtime: bedtime,
                    wakeTime: wakeTime,
                    durationMinutes: duration,
                    onEditBedtime: () => _editBedtime(scheduleId, weekday, bedtime),
                    onEditWakeTime: () => _editWakeTime(scheduleId, weekday, wakeTime),
                    onEditDuration: () => _editDuration(scheduleId, weekday, duration),
                    onCopy: () => _copySchedule(weekday),
                  ),
                );
              },
            ),
    );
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
      title: Text('คัดลอกตารางวัน${widget.weekdayNames[widget.fromWeekday - 1]}'),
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
