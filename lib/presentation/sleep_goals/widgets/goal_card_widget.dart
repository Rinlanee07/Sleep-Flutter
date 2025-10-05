// lib/presentation/sleep_goals/widgets/goal_card_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

/// GoalCardWidget
/// Props:
/// - title (String)
/// - value (String) : ค่าแสดง (เช่น "22:30", "8 ชั่วโมง")
/// - subtitle (String)
/// - icon (IconData)
/// - onTap (VoidCallback?) : เรียกเมื่อ tap เพื่อแก้ไข
///
/// เป็นการ์ดเรียบง่าย แสดงข้อมูลและไอคอนทางซ้าย
class GoalCardWidget extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onTap;

  const GoalCardWidget({
    Key? key,
    required this.title,
    required this.value,
    this.subtitle,
    this.icon,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 3.w),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(
          children: [
            if (icon != null)
              Container(
                padding: EdgeInsets.all(2.w),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: theme.colorScheme.primary, size: 18.sp),
              ),
            SizedBox(width: 4.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  if (subtitle != null) ...[
                    SizedBox(height: 6),
                    Text(subtitle!, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
            SizedBox(width: 2.w),
            // value + chevron (แสดง chevron เฉพาะเมื่อ onTap ไม่เป็น null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(value, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                if (onTap != null) ...[
                  SizedBox(height: 6),
                  Icon(Icons.chevron_right_rounded, size: 18, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
