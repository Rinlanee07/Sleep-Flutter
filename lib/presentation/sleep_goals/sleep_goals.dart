// lib/presentation/sleep_goals/sleep_goals_page.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';

import '../../data/db_helper.dart';
import 'widgets/goal_progress_widget.dart';
import 'widgets/goal_card_widget.dart';
import 'widgets/weekly_calendar_widget.dart';
import 'edit_schedule_page.dart';
import '../../widgets/app_background.dart';

class SleepGoalsPage extends StatefulWidget {
  const SleepGoalsPage({Key? key}) : super(key: key);

  @override
  State<SleepGoalsPage> createState() => _SleepGoalsPageState();
}

class _SleepGoalsPageState extends State<SleepGoalsPage> {
  final DatabaseHelper _db = DatabaseHelper();

  // UI state
  int? _goalId;
  String _bedtime = '22:30';
  String _wakeTime = '06:30';
  int _sleepDurationMinutes = 8 * 60;
  double _weeklyProgress = 0.0;
  int _currentWeekMetDays = 0;
  int _targetWeeklyGoals = 7;

  List<bool> _weeklyProgressList = List.filled(7, false);

  bool _loading = true;

  // ข้อมูลการนอนของวันนี้
  String? _todayBedtime;
  String? _todayWakeTime;
  int? _todayDuration; // ในหน่วยนาที

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    setState(() => _loading = true);

    final goals = await _db.getSleepGoals();
    if (goals.isEmpty) {
      final newId = await _db.insertSleepGoal({
        'name': 'Default Goal',
        'default_target_duration': _sleepDurationMinutes,
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
      _goalId = newId;
      await _createDefaultSchedules(newId);
    } else {
      _goalId = goals.first['id'] as int?;
    }

    if (_goalId != null) {
      final schedules = await _db.getSchedulesForGoal(_goalId!);
      if (schedules.isEmpty)
        await _createDefaultSchedules(_goalId!);
      else {
        final monday = schedules.firstWhere(
          (s) => (s['weekday'] as int) == 1,
          orElse: () => schedules.first,
        );
        setState(() {
          _bedtime = (monday['bedtime'] as String?) ?? _bedtime;
          _wakeTime = (monday['wakeup_time'] as String?) ?? _wakeTime;
          _sleepDurationMinutes =
              (monday['target_duration_min'] as int?) ?? _sleepDurationMinutes;
        });
      }
    }

    await _loadWeeklyProgress();
    await _loadTodaySleepData();
    setState(() => _loading = false);
  }

  Future<void> _createDefaultSchedules(int goalId) async {
    for (int wd = 1; wd <= 7; wd++) {
      await _db.insertSchedule({
        'sleep_goal_id': goalId,
        'weekday': wd,
        'bedtime': _bedtime,
        'bedtime_minutes': _timeStringToMinutes(_bedtime),
        'wakeup_time': _wakeTime,
        'wakeup_minutes': _timeStringToMinutes(_wakeTime),
        'target_duration_min': _sleepDurationMinutes,
        'is_active': 1,
        'alarm_enabled': 1,
        'alarm_time': _wakeTime,
        'alarm_minutes': _timeStringToMinutes(_wakeTime),
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> _loadWeeklyProgress() async {
    if (_goalId == null) return;
    final today = DateTime.now();
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final weekStartStr = DateFormat('yyyy-MM-dd').format(monday);
    final weekEndStr = DateFormat('yyyy-MM-dd').format(sunday);

    final List<Map<String, Object?>> rows = await (await _db.database).rawQuery(
      '''
      SELECT sleep_goal_schedule_id, met, date(evaluated_at) as eval_date
      FROM sleep_goal_results
      WHERE sleep_goal_id = ? AND met = 1 AND date(evaluated_at) BETWEEN ? AND ?
    ''',
      [_goalId, weekStartStr, weekEndStr],
    );

    final tempList = List<bool>.filled(7, false);
    for (final r in rows) {
      final evalDate = r['eval_date'] as String?;
      if (evalDate == null) continue;
      final d = DateTime.tryParse(evalDate);
      if (d == null) continue;
      final index = d.weekday - 1;
      if (index >= 0 && index < 7) tempList[index] = true;
    }

    final metDays = tempList.where((e) => e).length;
    setState(() {
      _weeklyProgressList = tempList;
      _currentWeekMetDays = metDays;
      _weeklyProgress = (_targetWeeklyGoals == 0)
          ? 0.0
          : (metDays / _targetWeeklyGoals * 100).clamp(0, 100).toDouble();
    });
  }

  int? _todayScheduleId; // เก็บ schedule_id สำหรับแก้ไข

  Future<void> _loadTodaySleepData() async {
    if (_goalId == null) return;

    final today = DateTime.now();
    final todayWeekday = today.weekday; // 1=Monday, 7=Sunday

    // ดึงข้อมูลจาก sleep_goal_schedules ตามวันในสัปดาห์
    final schedules = await _db.getSchedulesByWeekday(todayWeekday);

    if (schedules.isNotEmpty) {
      // หา schedule ของ goal ปัจจุบัน
      final todaySchedule = schedules.firstWhere(
        (s) => (s['sleep_goal_id'] as int?) == _goalId,
        orElse: () => schedules.first,
      );

      setState(() {
        _todayScheduleId = todaySchedule['id'] as int?;
        _todayBedtime = todaySchedule['bedtime'] as String?;
        _todayWakeTime = todaySchedule['wakeup_time'] as String?;
        _todayDuration = todaySchedule['target_duration_min'] as int?;
      });
    } else {
      setState(() {
        _todayScheduleId = null;
        _todayBedtime = null;
        _todayWakeTime = null;
        _todayDuration = null;
      });
    }
  }

  // ========================
  // Helpers: DB operations
  // ========================

  // ========================
  // Utility conversions
  // ========================
  static int _timeStringToMinutes(String? hhmm) {
    if (hhmm == null || hhmm.isEmpty) return 0;
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return h * 60 + m;
  }

  String _formatDurationMinutes(int minutes) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours > 0 && mins > 0) {
      return '$hours ชม. $mins นาที';
    } else if (hours > 0) {
      return '$hours ชั่วโมง';
    } else {
      return '$mins นาที';
    }
  }

  // ========================
  // แก้ไขเวลาเข้านอนของวันนี้
  // ========================
  Future<void> _editTodayBedtime() async {
    if (_todayScheduleId == null || _todayBedtime == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ไม่พบข้อมูลตารางการนอน')));
      return;
    }

    final initialTime = _toTimeOfDay(_todayBedtime!);
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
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

      // อัปเดตฐานข้อมูล
      await _db.updateSchedule(_todayScheduleId!, {
        'bedtime': formatted,
        'bedtime_minutes': _timeStringToMinutes(formatted),
      });

      // คำนวณ duration ใหม่
      await _recalculateTodayDuration();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('อัปเดตเวลาเข้านอนเป็น $formatted'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );

      // โหลดข้อมูลใหม่
      await _loadTodaySleepData();
    }
  }

  // ========================
  // แก้ไขเวลาตื่นของวันนี้
  // ========================
  Future<void> _editTodayWakeTime() async {
    if (_todayScheduleId == null || _todayWakeTime == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ไม่พบข้อมูลตารางการนอน')));
      return;
    }

    final initialTime = _toTimeOfDay(_todayWakeTime!);
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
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

      // อัปเดตฐานข้อมูล
      await _db.updateSchedule(_todayScheduleId!, {
        'wakeup_time': formatted,
        'wakeup_minutes': _timeStringToMinutes(formatted),
        'alarm_time': formatted,
        'alarm_minutes': _timeStringToMinutes(formatted),
      });

      // คำนวณ duration ใหม่
      await _recalculateTodayDuration();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('อัปเดตเวลาตื่นเป็น $formatted'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );

      // โหลดข้อมูลใหม่
      await _loadTodaySleepData();
    }
  }

  // ========================
  // คำนวณ duration ใหม่จากเวลานอนและเวลาตื่น
  // ========================
  Future<void> _recalculateTodayDuration() async {
    if (_todayScheduleId == null) return;

    // ดึงข้อมูลล่าสุดจากฐานข้อมูล
    final schedules = await _db.getSchedulesForGoal(_goalId!);
    final todaySchedule = schedules.firstWhere(
      (s) => (s['id'] as int?) == _todayScheduleId,
      orElse: () => {},
    );

    if (todaySchedule.isEmpty) return;

    final bedtime = todaySchedule['bedtime'] as String?;
    final wakeTime = todaySchedule['wakeup_time'] as String?;

    if (bedtime == null || wakeTime == null) return;

    final bedMinutes = _timeStringToMinutes(bedtime);
    final wakeMinutes = _timeStringToMinutes(wakeTime);

    // คำนวณระยะเวลา (ถ้าเวลาตื่นน้อยกว่าเวลานอน หมายถึงข้ามวัน)
    int durationMinutes = wakeMinutes - bedMinutes;
    if (durationMinutes <= 0) {
      durationMinutes += 24 * 60; // เพิ่ม 24 ชั่วโมง
    }

    // อัปเดต target_duration_min
    await _db.updateSchedule(_todayScheduleId!, {
      'target_duration_min': durationMinutes,
    });
  }

  TimeOfDay _toTimeOfDay(String hhmm) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return TimeOfDay(hour: h, minute: m);
  }

  // ========================
  // Reset goals (restore defaults)
  // ========================
  void _resetGoals() async {
    if (_goalId == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('รีเซ็ตเป้าหมาย'),
        content: const Text('คุณต้องการรีเซ็ตเป้าหมายการนอนทั้งหมดหรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('รีเซ็ต'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // reset local state + DB schedules
    setState(() {
      _bedtime = '22:30';
      _wakeTime = '06:30';
      _sleepDurationMinutes = 8 * 60;
    });

    // Reset schedules in DB
    if (_goalId != null) {
      final schedules = await _db.getSchedulesForGoal(_goalId!);
      for (final schedule in schedules) {
        await _db.updateSchedule(schedule['id'] as int, {
          'bedtime': _bedtime,
          'bedtime_minutes': _timeStringToMinutes(_bedtime),
          'wakeup_time': _wakeTime,
          'wakeup_minutes': _timeStringToMinutes(_wakeTime),
          'target_duration_min': _sleepDurationMinutes,
        });
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: const Text('รีเซ็ตเป้าหมายเรียบร้อยแล้ว')),
    );
    await _loadWeeklyProgress();
  }

  // ========================
  // Share progress (simple dialog)
  // ========================
  void _shareProgress() {
    final progressText =
        '''
🌙 ความคืบหน้าการนอนของฉัน

📊 สัปดาห์นี้: ${_weeklyProgress.toStringAsFixed(0)}%
⏰ เวลาเข้านอน: $_bedtime
☀️ เวลาตื่น: $_wakeTime
💤 ระยะเวลาการนอน: ${_formatDurationMinutes(_sleepDurationMinutes)}
''';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('แชร์ความคืบหน้า'),
        content: Text(progressText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ปิด'),
          ),
        ],
      ),
    );
  }

  // ========================
  // Build UI
  // ========================
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('เป้าหมายการนอน'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _resetGoals,
          ),
        ],
      ),
      body: AppBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: EdgeInsets.all(4.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GoalProgressWidget(
                      progressPercentage: _weeklyProgress,
                      goalTitle: 'ความคืบหน้าสัปดาห์นี้',
                      currentValue:
                          '${(_sleepDurationMinutes / 60).toStringAsFixed(1)} ชม.',
                      targetValue: '$_targetWeeklyGoals วัน/สัปดาห์',
                    ),
                    SizedBox(height: 3.h),

                    Text(
                      'ตารางการนอน',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2.h),

                    // ปุ่มแก้ไขตารางแยกแต่ละวัน
                    GoalCardWidget(
                      title: 'แก้ไขตารางรายวัน',
                      value: '7 วัน',
                      subtitle: 'ตั้งเวลาเข้านอน-ตื่นแยกแต่ละวัน',
                      icon: Icons.calendar_today_rounded,
                      onTap: () async {
                        if (_goalId != null) {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  EditSchedulePage(goalId: _goalId!),
                            ),
                          );
                          // โหลดข้อมูลใหม่หลังกลับมา
                          await _initData();
                        }
                      },
                    ),
                    SizedBox(height: 2.h),

                    // ข้อมูลการนอนของวันนี้
                    Text(
                      'การนอนของวันนี้',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                    SizedBox(height: 1.h),

                    GoalCardWidget(
                      title: 'เวลาเข้านอน',
                      value: _todayBedtime ?? 'ยังไม่มีข้อมูล',
                      subtitle: 'แตะเพื่อแก้ไขเวลาเข้านอนของวันนี้',
                      icon: Icons.bedtime_rounded,
                      onTap: _todayBedtime != null ? _editTodayBedtime : null,
                    ),
                    SizedBox(height: 2.h),

                    GoalCardWidget(
                      title: 'เวลาตื่น',
                      value: _todayWakeTime ?? 'ยังไม่มีข้อมูล',
                      subtitle: 'แตะเพื่อแก้ไขเวลาตื่นของวันนี้',
                      icon: Icons.wb_sunny_rounded,
                      onTap: _todayWakeTime != null ? _editTodayWakeTime : null,
                    ),
                    SizedBox(height: 2.h),

                    GoalCardWidget(
                      title: 'ระยะเวลาการนอน',
                      value: _todayDuration != null
                          ? _formatDurationMinutes(_todayDuration!)
                          : 'ยังไม่มีข้อมูล',
                      subtitle: 'จำนวนชั่วโมงในการนอนของวันนี้',
                      icon: Icons.timer_rounded,
                      onTap: null,
                    ),

                    SizedBox(height: 3.h),

                    WeeklyCalendarWidget(
                      weeklyProgress: _weeklyProgressList,
                      currentWeekGoals: _currentWeekMetDays,
                      targetWeeklyGoals: _targetWeeklyGoals,
                    ),

                    SizedBox(height: 3.h),

                    // Action buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _shareProgress,
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 2.h),
                            ),
                            child: const Text('แชร์ความคืบหน้า'),
                          ),
                        ),
                        SizedBox(width: 3.w),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              // ไปยังหน้ารายงาน (ถ้ามี routing)
                              Navigator.pushNamed(
                                context,
                                '/sleep-analysis-detail',
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 2.h),
                            ),
                            child: const Text('ดูรายงาน'),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 2.h),
                  ],
                ),
              ),
      ),
    );
  }
}
