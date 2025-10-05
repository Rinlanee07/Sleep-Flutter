// lib/presentation/sleep_goals/widgets/daily_schedule_card.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

/// Widget แสดงตารางการนอนของแต่ละวัน
/// Props:
/// - weekdayName (String) : ชื่อวัน เช่น "จันทร์"
/// - bedtime (String) : เวลาเข้านอน "HH:MM"
/// - wakeTime (String) : เวลาตื่น "HH:MM"
/// - durationMinutes (int) : ระยะเวลาการนอน (นาที)
/// - onEditBedtime, onEditWakeTime, onEditDuration : callback เมื่อแก้ไข
/// - onCopy : callback เมื่อต้องการคัดลอกตารางนี้ไปวันอื่น
class DailyScheduleCard extends StatelessWidget {
  final String weekdayName;
  final String bedtime;
  final String wakeTime;
  final int durationMinutes;
  final VoidCallback? onEditBedtime;
  final VoidCallback? onEditWakeTime;
  final VoidCallback? onEditDuration;
  final VoidCallback? onCopy;

  const DailyScheduleCard({
    Key? key,
    required this.weekdayName,
    required this.bedtime,
    required this.wakeTime,
    required this.durationMinutes,
    this.onEditBedtime,
    this.onEditWakeTime,
    this.onEditDuration,
    this.onCopy,
  }) : super(key: key);

  String _formatDuration(int minutes) {
    final hours = (minutes / 60).floor();
    final mins = minutes % 60;
    if (mins == 0) return '$hours ชม.';
    return '$hours ชม. $mins นาที';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.dividerColor),
      ),
      color: theme.colorScheme.surface,
      child: Padding(
        padding: EdgeInsets.all(3.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: ชื่อวัน + ปุ่มคัดลอก
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  weekdayName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
                if (onCopy != null)
                  IconButton(
                    icon: Icon(Icons.copy_rounded, size: 18.sp),
                    onPressed: onCopy,
                    tooltip: 'คัดลอกตารางนี้',
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
              ],
            ),
            SizedBox(height: 1.h),

            // เวลาเข้านอน
            _buildTimeRow(
              context,
              icon: Icons.bedtime_rounded,
              label: 'เข้านอน',
              time: bedtime,
              onTap: onEditBedtime,
            ),
            SizedBox(height: 1.h),

            // เวลาตื่น
            _buildTimeRow(
              context,
              icon: Icons.wb_sunny_rounded,
              label: 'ตื่นนอน',
              time: wakeTime,
              onTap: onEditWakeTime,
            ),
            SizedBox(height: 1.h),

            // ระยะเวลาการนอน
            _buildTimeRow(
              context,
              icon: Icons.timer_rounded,
              label: 'ระยะเวลา',
              time: _formatDuration(durationMinutes),
              onTap: onEditDuration,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String time,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 2.w),
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withOpacity(0.03),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(1.5.w),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                icon,
                color: theme.colorScheme.primary,
                size: 16.sp,
              ),
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              time,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
            SizedBox(width: 2.w),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: theme.colorScheme.onSurface.withOpacity(0.4),
            ),
          ],
        ),
      ),
    );
  }
}
