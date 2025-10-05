// lib/presentation/sleep_goals/widgets/weekly_calendar_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

/// WeeklyCalendarWidget
/// Props:
/// - weeklyProgress (List<bool>) : ความยาว 7 (1..7) true = met, false = not met
/// - currentWeekGoals (int) : จำนวนวันที่บรรลุในสัปดาห์
/// - targetWeeklyGoals (int)
///
/// แสดง 7 ช่อง (Mon..Sun) แบบเรียบง่าย และตัวเลขสรุป
class WeeklyCalendarWidget extends StatelessWidget {
  final List<bool> weeklyProgress; // length should be 7
  final int currentWeekGoals;
  final int targetWeeklyGoals;

  const WeeklyCalendarWidget({
    Key? key,
    required this.weeklyProgress,
    required this.currentWeekGoals,
    required this.targetWeeklyGoals,
  })  : assert(weeklyProgress.length == 7, 'weeklyProgress ต้องยาว 7'),
        super(key: key);

  static const List<String> _weekdayShort = ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา']; // Mon..Sun in Thai short

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ความสม่ำเสมอรายสัปดาห์', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        SizedBox(height: 2.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(7, (index) {
            final met = weeklyProgress[index];
            return Column(
              children: [
                Container(
                  width: 10.w,
                  height: 10.w,
                  decoration: BoxDecoration(
                    color: met ? theme.colorScheme.primary : theme.dividerColor.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: met
                      ? Center(child: Icon(Icons.check, size: 12.sp, color: Colors.white))
                      : null,
                ),
                SizedBox(height: 1.h),
                Text(_weekdayShort[index], style: theme.textTheme.bodySmall),
              ],
            );
          }),
        ),
        SizedBox(height: 2.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('วันที่บรรลุ: $currentWeekGoals / $targetWeeklyGoals', style: theme.textTheme.bodyMedium),
            // Optional: a small progress indicator
            Text('${((currentWeekGoals / (targetWeeklyGoals == 0 ? 1 : targetWeeklyGoals)) * 100).clamp(0,100).toStringAsFixed(0)}%', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
      ],
    );
  }
}
