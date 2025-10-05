// lib/presentation/sleep_goals/widgets/goal_progress_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

/// GoalProgressWidget
/// Props:
/// - progressPercentage (double) : 0..100
/// - goalTitle (String)
/// - currentValue (String) : เช่น "7.2 ชม."
/// - targetValue (String) : เช่น "8.0 ชม."
///
/// ใช้แสดง summary ด้านบน: progress bar + current / target
class GoalProgressWidget extends StatelessWidget {
  final double progressPercentage;
  final String goalTitle;
  final String currentValue;
  final String targetValue;

  const GoalProgressWidget({
    Key? key,
    required this.progressPercentage,
    required this.goalTitle,
    required this.currentValue,
    required this.targetValue,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = (progressPercentage.clamp(0.0, 100.0) / 100.0);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: theme.colorScheme.surface,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 4.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title + percentage
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  goalTitle,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${progressPercentage.toStringAsFixed(0)}%',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            SizedBox(height: 2.h),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 12,
                backgroundColor: theme.colorScheme.onSurface.withOpacity(0.06),
                valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
              ),
            ),
            SizedBox(height: 2.h),

            // current vs target
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ปัจจุบัน', style: theme.textTheme.bodySmall),
                    SizedBox(height: 4),
                    Text(currentValue, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('เป้าหมาย', style: theme.textTheme.bodySmall),
                    SizedBox(height: 4),
                    Text(targetValue, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
