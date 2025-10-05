// lib/presentation/sleep_goals/sleep_goals_page.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';

import '../../data/db_helper.dart';
import 'widgets/goal_progress_widget.dart';
import 'widgets/goal_card_widget.dart';
import 'widgets/weekly_calendar_widget.dart';
import 'edit_schedule_page.dart';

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
  String _sleepDurationLabel = '8 ชั่วโมง';
  int _sleepDurationMinutes = 8 * 60;
  double _weeklyProgress = 0.0;
  int _currentWeekMetDays = 0;
  int _targetWeeklyGoals = 7;

  List<bool> _weeklyProgressList = List.filled(7, false);

  bool _loading = true;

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
      if (schedules.isEmpty) await _createDefaultSchedules(_goalId!);
      else {
        final monday = schedules.firstWhere(
          (s) => (s['weekday'] as int) == 1,
          orElse: () => schedules.first,
        );
        setState(() {
          _bedtime = (monday['bedtime'] as String?) ?? _bedtime;
          _wakeTime = (monday['wakeup_time'] as String?) ?? _wakeTime;
          _sleepDurationMinutes = (monday['target_duration_min'] as int?) ?? _sleepDurationMinutes;
          _sleepDurationLabel = _minutesToLabel(_sleepDurationMinutes);
        });
      }
    }

    await _loadWeeklyProgress();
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

    final List<Map<String, Object?>> rows = await (await _db.database).rawQuery('''
      SELECT sleep_goal_schedule_id, met, date(evaluated_at) as eval_date
      FROM sleep_goal_results
      WHERE sleep_goal_id = ? AND met = 1 AND date(evaluated_at) BETWEEN ? AND ?
    ''', [_goalId, weekStartStr, weekEndStr]);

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

  // ========================
  // Helpers: Time pickers / apply changes to DB (apply to all weekdays)
  // ========================
  Future<void> _showTimePicker(BuildContext context, String type) async {
    final initial = type == 'bedtime' ? _toTimeOfDay(_bedtime) : _toTimeOfDay(_wakeTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => Theme(data: Theme.of(ctx).copyWith(
        timePickerTheme: TimePickerThemeData(
          backgroundColor: Theme.of(ctx).colorScheme.surface,
          hourMinuteTextColor: Theme.of(ctx).colorScheme.onSurface,
        ),
      ), child: child!),
    );

    if (picked != null) {
      final formatted = '${picked.hour.toString().padLeft(2,'0')}:${picked.minute.toString().padLeft(2,'0')}';
      if (type == 'bedtime') {
        setState(() => _bedtime = formatted);
        await _saveTimeToAllSchedules(bedtime: formatted);
      } else {
        setState(() => _wakeTime = formatted);
        await _saveTimeToAllSchedules(wakeupTime: formatted);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(type == 'bedtime' ? 'อัปเดตเวลาเข้านอนเรียบร้อยแล้ว' : 'อัปเดตเวลาตื่นเรียบร้อยแล้ว'),
          backgroundColor: Theme.of(context).colorScheme.primary),
      );
    }
  }

  Future<void> _showDurationPicker(BuildContext context) async {
    final options = [6,7,8,9];
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return Padding(
          padding: EdgeInsets.all(4.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('เลือกระยะเวลาการนอน', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              SizedBox(height: 2.h),
              ...options.map((h) => ListTile(
                title: Text('$h ชั่วโมง'),
                onTap: () async {
                  Navigator.pop(context);
                  setState(() {
                    _sleepDurationMinutes = h * 60;
                    _sleepDurationLabel = '${h} ชั่วโมง';
                  });
                  await _saveDurationToAllSchedules(_sleepDurationMinutes);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('อัปเดตระยะเวลาการนอนเป็น ${h} ชั่วโมง'), backgroundColor: Theme.of(context).colorScheme.primary));
                },
              )).toList(),
            ],
          ),
        );
      }
    );
  }

  // บันทึก bedtime/wakeup สำหรับทุก weekday ของ goal เดียว (simple mode)
  Future<void> _saveTimeToAllSchedules({String? bedtime, String? wakeupTime}) async {
    if (_goalId == null) return;
    final schedules = await _db.getSchedulesForGoal(_goalId!);
    for (int wd = 1; wd <= 7; wd++) {
      // หา existing schedule for this weekday
      final existing = schedules.firstWhere((s) => (s['weekday'] as int) == wd, orElse: () => {});
      final payload = <String, dynamic>{};
      if (bedtime != null) {
        payload['bedtime'] = bedtime;
        payload['bedtime_minutes'] = _timeStringToMinutes(bedtime);
      }
      if (wakeupTime != null) {
        payload['wakeup_time'] = wakeupTime;
        payload['wakeup_minutes'] = _timeStringToMinutes(wakeupTime);
        // also set alarm default to wake time
        payload['alarm_time'] = wakeupTime;
        payload['alarm_minutes'] = _timeStringToMinutes(wakeupTime);
      }
      if (existing.isNotEmpty) {
        await _db.updateSchedule(existing['id'] as int, payload);
      } else {
        // insert
        final map = {
          'sleep_goal_id': _goalId,
          'weekday': wd,
          'is_active': 1,
          'created_at': DateTime.now().toIso8601String(),
        };
        if (bedtime != null) {
          map['bedtime'] = bedtime;
          map['bedtime_minutes'] = _timeStringToMinutes(bedtime);
        }
        if (wakeupTime != null) {
          map['wakeup_time'] = wakeupTime;
          map['wakeup_minutes'] = _timeStringToMinutes(wakeupTime);
          map['alarm_enabled'] = 1;
          map['alarm_time'] = wakeupTime;
          map['alarm_minutes'] = _timeStringToMinutes(wakeupTime);
        }
        await _db.insertSchedule(map);
      }
    }
  }

  Future<void> _saveDurationToAllSchedules(int minutes) async {
    if (_goalId == null) return;
    final schedules = await _db.getSchedulesForGoal(_goalId!);
    for (int wd = 1; wd <= 7; wd++) {
      final existing = schedules.firstWhere((s) => (s['weekday'] as int) == wd, orElse: () => {});
      final payload = {'target_duration_min': minutes};
      if (existing.isNotEmpty) {
        await _db.updateSchedule(existing['id'] as int, payload);
      } else {
        await _db.insertSchedule({
          'sleep_goal_id': _goalId,
          'weekday': wd,
          'target_duration_min': minutes,
          'is_active': 1,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    }
  }

  // ========================
  // Utility conversions
  // ========================
  TimeOfDay _toTimeOfDay(String hhmm) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return TimeOfDay(hour: h, minute: m);
  }

  static int _timeStringToMinutes(String? hhmm) {
    if (hhmm == null || hhmm.isEmpty) return 0;
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return h * 60 + m;
  }

  String _minutesToLabel(int minutes) {
    final h = (minutes / 60).round();
    return '$h ชั่วโมง';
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
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ยกเลิก')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('รีเซ็ต')),
        ],
      )
    );

    if (confirm != true) return;

    // reset local state + DB schedules
    setState(() {
      _bedtime = '22:30';
      _wakeTime = '06:30';
      _sleepDurationMinutes = 8 * 60;
      _sleepDurationLabel = '8 ชั่วโมง';
    });

    await _saveTimeToAllSchedules(bedtime: _bedtime, wakeupTime: _wakeTime);
    await _saveDurationToAllSchedules(_sleepDurationMinutes);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('รีเซ็ตเป้าหมายเรียบร้อยแล้ว')));
    await _loadWeeklyProgress();
  }

  // ========================
  // Share progress (simple dialog)
  // ========================
  void _shareProgress() {
    final progressText = '''
🌙 ความคืบหน้าการนอนของฉัน

📊 สัปดาห์นี้: ${_weeklyProgress.toStringAsFixed(0)}%
⏰ เวลาเข้านอน: $_bedtime
☀️ เวลาตื่น: $_wakeTime
💤 ระยะเวลาการนอน: ${_minutesToLabel(_sleepDurationMinutes)}
''';
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('แชร์ความคืบหน้า'),
      content: Text(progressText),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ปิด'))],
    ));
  }

  // ========================
  // Build UI
  // ========================
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('เป้าหมายการนอน'),
        leading: BackButton(color: theme.colorScheme.onSurface),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _resetGoals),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(4.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GoalProgressWidget(
                    progressPercentage: _weeklyProgress,
                    goalTitle: 'ความคืบหน้าสัปดาห์นี้',
                    currentValue: '${(_sleepDurationMinutes/60).toStringAsFixed(1)} ชม.',
                    targetValue: '$_targetWeeklyGoals วัน/สัปดาห์',
                  ),
                  SizedBox(height: 3.h),

                  Text('ตารางการนอน', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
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
                            builder: (_) => EditSchedulePage(goalId: _goalId!),
                          ),
                        );
                        // โหลดข้อมูลใหม่หลังกลับมา
                        await _initData();
                      }
                    },
                  ),
                  SizedBox(height: 2.h),

                  // ตั้งค่าเร็วสำหรับทุกวัน
                  Text('ตั้งค่าเร็ว (ทุกวัน)', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface.withOpacity(0.6))),
                  SizedBox(height: 1.h),

                  GoalCardWidget(
                    title: 'เวลาเข้านอน',
                    value: _bedtime,
                    subtitle: 'แตะเพื่อเปลี่ยนเวลา (จะบันทึกทุกวัน)',
                    icon: Icons.bedtime_rounded,
                    onTap: () => _showTimePicker(context, 'bedtime'),
                  ),
                  SizedBox(height: 2.h),

                  GoalCardWidget(
                    title: 'เวลาตื่น',
                    value: _wakeTime,
                    subtitle: 'แตะเพื่อเปลี่ยนเวลา (จะบันทึกทุกวัน)',
                    icon: Icons.wb_sunny_rounded,
                    onTap: () => _showTimePicker(context, 'wakeTime'),
                  ),
                  SizedBox(height: 2.h),

                  GoalCardWidget(
                    title: 'ระยะเวลาการนอน',
                    value: _sleepDurationLabel,
                    subtitle: 'แตะเพื่อเลือกระยะเวลา (จะบันทึกทุกวัน)',
                    icon: Icons.timer_rounded,
                    onTap: () => _showDurationPicker(context),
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
                          style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 2.h)),
                          child: const Text('แชร์ความคืบหน้า'),
                        ),
                      ),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            // ไปยังหน้ารายงาน (ถ้ามี routing)
                            Navigator.pushNamed(context, '/sleep-analysis-detail');
                          },
                          style: OutlinedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 2.h)),
                          child: const Text('ดูรายงาน'),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),
                ],
              ),
            ),
    );
  }
}
