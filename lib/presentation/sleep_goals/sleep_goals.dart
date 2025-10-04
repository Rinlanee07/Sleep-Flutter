import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../core/app_export.dart';
import '../../widgets/custom_icon_widget.dart';
import './widgets/achievement_badge_widget.dart';
import './widgets/goal_card_widget.dart';
import './widgets/goal_progress_widget.dart';
import './widgets/notification_settings_widget.dart';
import './widgets/smart_suggestions_widget.dart';
import './widgets/weekly_calendar_widget.dart';

class SleepGoals extends StatefulWidget {
  const SleepGoals({super.key});

  @override
  State<SleepGoals> createState() => _SleepGoalsState();
}

class _SleepGoalsState extends State<SleepGoals> {
  bool _notificationsEnabled = true;
  String _selectedNotificationTime = '30 นาทีก่อนเวลานอน';

  // Mock data for sleep goals
  final Map<String, dynamic> _sleepGoalsData = {
    'weeklyProgress': 75.0,
    'currentSleepHours': 7.2,
    'targetSleepHours': 8.0,
    'bedtime': '22:30',
    'wakeTime': '06:30',
    'sleepDuration': '8 ชั่วโมง',
    'sleepQuality': 'ปรับปรุงคุณภาพโดยรวม',
    'weeklyConsistency': [true, true, false, true, true, false, true],
    'currentWeekGoals': 5,
    'targetWeeklyGoals': 7,
  };

  final List<Map<String, dynamic>> _achievements = [
    {
      'title': 'นักนอนต่อเนื่อง',
      'description': '7 วันติดต่อกัน',
      'icon': Icons.local_fire_department_rounded,
      'isUnlocked': true,
      'color': Colors.orange,
    },
    {
      'title': 'คุณภาพดีเยี่ยม',
      'description': 'คะแนนคุณภาพ 90+',
      'icon': Icons.star_rounded,
      'isUnlocked': true,
      'color': Colors.amber,
    },
    {
      'title': 'พัฒนาการต่อเนื่อง',
      'description': 'ปรับปรุง 30 วัน',
      'icon': Icons.trending_up_rounded,
      'isUnlocked': false,
      'color': Colors.green,
    },
    {
      'title': 'แชมป์การนอน',
      'description': 'เป้าหมาย 100 วัน',
      'icon': Icons.emoji_events_rounded,
      'isUnlocked': false,
      'color': Colors.purple,
    },
  ];

  final List<Map<String, dynamic>> _smartSuggestions = [
    {
      'title': 'ปรับเวลานอนให้เร็วขึ้น 15 นาที',
      'description':
          'จากข้อมูลการนอนของคุณ แนะนำให้นอนเร็วขึ้นเพื่อให้ได้นอนครบ 8 ชั่วโมง',
      'icon': 'bedtime',
      'type': 'bedtime_adjustment',
      'value': '22:15',
    },
    {
      'title': 'เพิ่มความสม่ำเสมอในวันหยุด',
      'description': 'คุณมักจะนอนดึกในวันเสาร์-อาทิตย์ ลองรักษาเวลานอนให้คงที่',
      'icon': 'calendar_today',
      'type': 'consistency_improvement',
    },
    {
      'title': 'ตั้งเป้าหมายการนอนหลับลึก',
      'description': 'เพิ่มเวลาการนอนหลับลึกโดยหลีกเลี่ยงคาเฟอีนหลัง 14:00 น.',
      'icon': 'nights_stay',
      'type': 'deep_sleep_improvement',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'เป้าหมายการนอน',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: CustomIconWidget(
            iconName: 'arrow_back_ios',
            color: theme.colorScheme.onSurface,
            size: 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: CustomIconWidget(
              iconName: 'refresh',
              color: theme.colorScheme.primary,
              size: 24,
            ),
            onPressed: _resetGoals,
            tooltip: 'รีเซ็ตเป้าหมาย',
          ),
          SizedBox(width: 2.w),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(4.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Weekly Progress Section
            GoalProgressWidget(
              progressPercentage: _sleepGoalsData['weeklyProgress'] as double,
              goalTitle: 'ความคืบหนาสัปดาห์นี้',
              currentValue:
                  '${(_sleepGoalsData['currentSleepHours'] as double).toStringAsFixed(1)} ชม.',
              targetValue:
                  '${(_sleepGoalsData['targetSleepHours'] as double).toStringAsFixed(1)} ชม.',
            ),

            SizedBox(height: 3.h),

            // Sleep Schedule Goals
            Text(
              'ตารางการนอน',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 2.h),

            GoalCardWidget(
              title: 'เวลาเข้านอน',
              value: _sleepGoalsData['bedtime'] as String,
              subtitle: 'เวลาที่เหมาะสมสำหรับคุณ',
              icon: Icons.bedtime_rounded,
              onTap: () => _showTimePicker(context, 'bedtime'),
            ),

            SizedBox(height: 2.h),

            GoalCardWidget(
              title: 'เวลาตื่น',
              value: _sleepGoalsData['wakeTime'] as String,
              subtitle: 'เวลาตื่นที่สม่ำเสมอ',
              icon: Icons.wb_sunny_rounded,
              onTap: () => _showTimePicker(context, 'wakeTime'),
            ),

            SizedBox(height: 2.h),

            GoalCardWidget(
              title: 'ระยะเวลาการนอน',
              value: _sleepGoalsData['sleepDuration'] as String,
              subtitle: 'เป้าหมายการนอนต่อคืน',
              icon: Icons.timer_rounded,
              onTap: () => _showDurationPicker(context),
            ),

            SizedBox(height: 2.h),

            GoalCardWidget(
              title: 'เป้าหมายคุณภาพ',
              value: _sleepGoalsData['sleepQuality'] as String,
              subtitle: 'โฟกัสการปรับปรุง',
              icon: Icons.star_rounded,
              onTap: () => _showQualityGoalPicker(context),
            ),

            SizedBox(height: 3.h),

            // Weekly Consistency
            WeeklyCalendarWidget(
              weeklyProgress:
                  (_sleepGoalsData['weeklyConsistency'] as List).cast<bool>(),
              currentWeekGoals: _sleepGoalsData['currentWeekGoals'] as int,
              targetWeeklyGoals: _sleepGoalsData['targetWeeklyGoals'] as int,
            ),

            SizedBox(height: 3.h),

            // Achievement Badges
            Text(
              'ความสำเร็จ',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 2.h),

            SizedBox(
              height: 20.h,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _achievements.length,
                separatorBuilder: (context, index) => SizedBox(width: 3.w),
                itemBuilder: (context, index) {
                  final achievement = _achievements[index];
                  return AchievementBadgeWidget(
                    title: achievement['title'] as String,
                    description: achievement['description'] as String,
                    icon: achievement['icon'] as IconData,
                    isUnlocked: achievement['isUnlocked'] as bool,
                    badgeColor: achievement['color'] as Color,
                  );
                },
              ),
            ),

            SizedBox(height: 3.h),

            // Notification Settings
            NotificationSettingsWidget(
              isEnabled: _notificationsEnabled,
              selectedTime: _selectedNotificationTime,
              onToggle: (value) {
                setState(() {
                  _notificationsEnabled = value;
                });
              },
              onTimeSelect: () => _showNotificationTimePicker(context),
            ),

            SizedBox(height: 3.h),

            // Smart Suggestions
            SmartSuggestionsWidget(
              suggestions: _smartSuggestions,
              onSuggestionTap: _applySuggestion,
            ),

            SizedBox(height: 3.h),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _shareProgress,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 2.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CustomIconWidget(
                          iconName: 'share',
                          color: Colors.white,
                          size: 20,
                        ),
                        SizedBox(width: 2.w),
                        Text(
                          'แชร์ความคืบหน้า',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/sleep-analysis-detail'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      padding: EdgeInsets.symmetric(vertical: 2.h),
                      side: BorderSide(
                        color: theme.colorScheme.primary,
                        width: 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CustomIconWidget(
                          iconName: 'analytics',
                          color: theme.colorScheme.primary,
                          size: 20,
                        ),
                        SizedBox(width: 2.w),
                        Text(
                          'ดูรายงาน',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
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

  void _showTimePicker(BuildContext context, String type) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: type == 'bedtime'
          ? const TimeOfDay(hour: 22, minute: 30)
          : const TimeOfDay(hour: 6, minute: 30),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: Theme.of(context).colorScheme.surface,
              hourMinuteTextColor: Theme.of(context).colorScheme.onSurface,
              dayPeriodTextColor: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        final formattedTime =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
        _sleepGoalsData[type] = formattedTime;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            type == 'bedtime'
                ? 'อัปเดตเวลาเข้านอนเรียบร้อยแล้ว'
                : 'อัปเดตเวลาตื่นเรียบร้อยแล้ว',
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
    }
  }

  void _showDurationPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(4.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'เลือกระยะเวลาการนอน',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              SizedBox(height: 3.h),
              ...['6 ชั่วโมง', '7 ชั่วโมง', '8 ชั่วโมง', '9 ชั่วโมง']
                  .map((duration) {
                return ListTile(
                  title: Text(duration),
                  onTap: () {
                    setState(() {
                      _sleepGoalsData['sleepDuration'] = duration;
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('อัปเดตระยะเวลาการนอนเป็น $duration'),
                        backgroundColor: Theme.of(context).colorScheme.primary,
                      ),
                    );
                  },
                );
              }).toList(),
              SizedBox(height: 2.h),
            ],
          ),
        );
      },
    );
  }

  void _showQualityGoalPicker(BuildContext context) {
    final qualityOptions = [
      'ปรับปรุงคุณภาพโดยรวม',
      'เพิ่มการนอนหลับลึก',
      'ลดการกระสับกระส่าย',
      'ตื่นสดชื่นมากขึ้น',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(4.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'เลือกเป้าหมายคุณภาพการนอน',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              SizedBox(height: 3.h),
              ...qualityOptions.map((option) {
                return ListTile(
                  title: Text(option),
                  onTap: () {
                    setState(() {
                      _sleepGoalsData['sleepQuality'] = option;
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('อัปเดตเป้าหมายคุณภาพเรียบร้อยแล้ว'),
                        backgroundColor: Theme.of(context).colorScheme.primary,
                      ),
                    );
                  },
                );
              }).toList(),
              SizedBox(height: 2.h),
            ],
          ),
        );
      },
    );
  }

  void _showNotificationTimePicker(BuildContext context) {
    final timeOptions = [
      '15 นาทีก่อนเวลานอน',
      '30 นาทีก่อนเวลานอน',
      '1 ชั่วโมงก่อนเวลานอน',
      '2 ชั่วโมงก่อนเวลานอน',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(4.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'เลือกเวลาแจ้งเตือน',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              SizedBox(height: 3.h),
              ...timeOptions.map((option) {
                return ListTile(
                  title: Text(option),
                  trailing: _selectedNotificationTime == option
                      ? CustomIconWidget(
                          iconName: 'check',
                          color: Theme.of(context).colorScheme.primary,
                          size: 24,
                        )
                      : null,
                  onTap: () {
                    setState(() {
                      _selectedNotificationTime = option;
                    });
                    Navigator.pop(context);
                  },
                );
              }).toList(),
              SizedBox(height: 2.h),
            ],
          ),
        );
      },
    );
  }

  void _applySuggestion(Map<String, dynamic> suggestion) {
    final type = suggestion['type'] as String?;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          'ใช้คำแนะนำนี้?',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        content: Text(
          suggestion['description'] as String? ?? '',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              if (type == 'bedtime_adjustment') {
                setState(() {
                  _sleepGoalsData['bedtime'] =
                      suggestion['value'] as String? ?? '22:15';
                });
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('ใช้คำแนะนำเรียบร้อยแล้ว'),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                ),
              );
            },
            child: Text('ใช้คำแนะนำ'),
          ),
        ],
      ),
    );
  }

  void _resetGoals() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          'รีเซ็ตเป้าหมาย',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        content: Text(
          'คุณต้องการรีเซ็ตเป้าหมายการนอนทั้งหมดหรือไม่?',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _sleepGoalsData['bedtime'] = '22:30';
                _sleepGoalsData['wakeTime'] = '06:30';
                _sleepGoalsData['sleepDuration'] = '8 ชั่วโมง';
                _sleepGoalsData['sleepQuality'] = 'ปรับปรุงคุณภาพโดยรวม';
                _notificationsEnabled = true;
                _selectedNotificationTime = '30 นาทีก่อนเวลานอน';
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('รีเซ็ตเป้าหมายเรียบร้อยแล้ว'),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text('รีเซ็ต'),
          ),
        ],
      ),
    );
  }

  void _shareProgress() {
    final progressText = '''
🌙 ความคืบหน้าการนอนของฉัน

📊 สัปดาห์นี้: ${_sleepGoalsData['weeklyProgress']}%
⏰ เวลาเข้านอน: ${_sleepGoalsData['bedtime']}
☀️ เวลาตื่น: ${_sleepGoalsData['wakeTime']}
💤 ระยะเวลาการนอน: ${_sleepGoalsData['sleepDuration']}

#SleepTracker #HealthyLifestyle
    ''';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('คัดลอกข้อความแชร์เรียบร้อยแล้ว'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        action: SnackBarAction(
          label: 'ดู',
          textColor: Colors.white,
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: Theme.of(context).colorScheme.surface,
                title: Text('ข้อความแชร์'),
                content: Text(progressText),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('ปิด'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
