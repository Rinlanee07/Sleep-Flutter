import 'package:flutter/material.dart';
import '../../widgets/app_background.dart';

//
// =====================
// โมเดลข้อมูล (Data models)
// =====================
//


/// รายละเอียดการนอน: เวลานอน / เวลาตื่น และคำนวณระยะเวลา
class SleepDetails {
  /// เวลาเข้านอน (DateTime)
  final DateTime bedtime;

  /// เวลาเลิกนอน (wake time)
  final DateTime waketime;

  SleepDetails({
    required this.bedtime,
    required this.waketime,
  });

  /// คำนวณระยะเวลาการนอนเป็น Duration
  /// รองรับกรณีข้ามเที่ยงคืน (เช่น นอน 23:00 ตื่น 07:00)
  Duration get duration {
    DateTime start = bedtime;
    DateTime end = waketime;
    if (end.isBefore(start) || end.isAtSameMomentAs(start)) {
      // ถ้าตื่นก่อนหรือเท่ากับเวลาเข้านอน => ข้ามวันถัดไป
      end = end.add(const Duration(days: 1));
    }
    return end.difference(start);
  }

  /// คืนค่าเวลาเป็นรูปแบบ HH:mm (สำหรับแสดง)
  String formatTime(DateTime t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String get bedtimeString => formatTime(bedtime);
  String get waketimeString => formatTime(waketime);

  /// คืนค่าเป็น ชั่วโมง:นาที เช่น 7h 30m
  String get durationString {
    final d = duration;
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return '${h}h ${m}m';
  }
}

/// คะแนนคุณภาพการนอน (percentage 0..100)
class SleepQuality {
  final double percentage;

  SleepQuality(this.percentage)
      : assert(percentage >= 0 && percentage <= 100,
            'percentage ต้องอยู่ระหว่าง 0 ถึง 100');

  String get percentLabel => '${percentage.toStringAsFixed(0)}%';
}

/// ระดับความรู้สึกหลังตื่น (mood rating)
class MoodRating {
  /// ค่า 1..5 (1 แย่สุด, 5 ดีสุด)
  final int rating;

  MoodRating(this.rating)
      : assert(rating >= 1 && rating <= 5, 'rating อยู่ในช่วง 1..5');

  /// แปลงเป็นคำอธิบาย
  String get label {
    switch (rating) {
      case 1:
        return 'แย่มาก';
      case 2:
        return 'ไม่ดี';
      case 3:
        return 'ปกติ';
      case 4:
        return 'ดี';
      case 5:
        return 'ยอดเยี่ยม';
      default:
        return 'ไม่ทราบ';
    }
  }

  /// ไอคอน/อีโมติคอนแบบง่าย
  String get emoji {
    switch (rating) {
      case 1:
        return '😫';
      case 2:
        return '😕';
      case 3:
        return '😐';
      case 4:
        return '🙂';
      case 5:
        return '😄';
      default:
        return '❓';
    }
  }
}

//
// =====================
// ตัวจัดการ/คำนวณ (Logic / Service)
// =====================
//


/// ตัวจัดการข้อมูลการนอน (คำนวณค่าพื้นฐาน)
class SleepManager {
  final SleepDetails details;

  SleepManager(this.details);

  /// ตัวอย่างฟังก์ชันคำนวณ quality แบบง่าย:
  /// - ถ้านอน >= 7.5 ชม => ให้ 95%
  /// - 6-7.5 ชม => ให้ 80%
  /// - 5-6 ชม => ให้ 60%
  /// - <5 => ให้ 40%
  /// นอกจากนี้ลดเปอร์เซ็นต์จาก fragmentation หรือความไม่สม่ำเสมอ (ไม่ใส่ที่นี่)
  SleepQuality computeQuality() {
    final hours = details.duration.inMinutes / 60.0;
    double pct;
    if (hours >= 8) {
      pct = 98;
    } else if (hours >= 7.5) {
      pct = 95;
    } else if (hours >= 6) {
      pct = 80;
    } else if (hours >= 5) {
      pct = 60;
    } else {
      pct = 40;
    }

    // ปรับเล็กน้อยตามชั่วโมงเศษ
    // ตย. เพิ่มขึ้นเล็กน้อยตามนาทีน้อยกว่า 60
    final extra = (details.duration.inMinutes.remainder(60) / 60.0) * 2.0;
    pct = (pct + extra).clamp(0.0, 100.0);

    return SleepQuality(pct);
  }

  /// สมมติ: คำนวณ mood suggestion จาก quality
  MoodRating suggestMood() {
    final q = computeQuality().percentage;
    if (q >= 90) return MoodRating(5);
    if (q >= 80) return MoodRating(4);
    if (q >= 60) return MoodRating(3);
    if (q >= 45) return MoodRating(2);
    return MoodRating(1);
  }
}

//
// =====================
// UI: ตัวอย่างหน้าแสดงผลสรุปการนอน
// =====================
//


class SleepSummaryPage extends StatefulWidget {
  const SleepSummaryPage({super.key});

  @override
  State<SleepSummaryPage> createState() => _SleepSummaryPageState();
}

class _SleepSummaryPageState extends State<SleepSummaryPage> {
  // ตัวอย่างข้อมูลเริ่มต้น (คุณสามารถดัดแปลง หรือเชื่อมกับ DB / API)
  // คอมเมนต์ภาษาไทย: กำหนดเวลาเข้านอนเป็น 22:30 และเวลาตื่น 07:30 (ข้ามคืน)
  SleepDetails _details = SleepDetails(
    bedtime: DateTime(2025, 1, 1, 22, 30),
    waketime: DateTime(2025, 1, 2, 7, 30),
  );

  late final SleepManager _manager;
  late SleepQuality _quality;
  MoodRating _mood = MoodRating(3); // เริ่มต้นด้วย mood ปกติ

  @override
  void initState() {
    super.initState();
    _manager = SleepManager(_details);
    _quality = _manager.computeQuality();
    // ไม่ต้องตั้งค่า mood จาก suggestion อีกแล้ว เพราะเราจะให้ผู้ใช้เลือกเอง
  }

  @override
  Widget build(BuildContext context) {
    // ค่า percent เป็น 0..1 สำหรับ CircularProgressIndicator
    final percentForIndicator = (_quality.percentage / 100).clamp(0.0, 1.0);

    return AppBackground(
      blurAmount: 20.0,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: const Text('Mood Score'),
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            children: [
              const SizedBox(height: 10),
              // วันที่ต่างๆ (simplified)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  _DayPill(day: 'Mon'),
                  SizedBox(width: 8),
                  _DayPill(day: 'Tue'),
                  SizedBox(width: 8),
                  _DayPill(day: 'Today', selected: true),
                  SizedBox(width: 8),
                  _DayPill(day: 'Thu'),
                  SizedBox(width: 8),
                  _DayPill(day: 'Fri'),
                ],
              ),
              const SizedBox(height: 24),

              // วงกลมแสดงเปอร์เซ็นต์การนอน
              Center(
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // เบื้องหลังวงกลม (CircularProgressIndicator)
                      SizedBox(
                        width: 200,
                        height: 200,
                        child: CircularProgressIndicator(
                          value: percentForIndicator,
                          strokeWidth: 12,
                          backgroundColor: Colors.white12,
                          // อย่าใส่สีคงที่เยอะเกินไป => ใช้ธีม
                        ),
                      ),
                      // ข้อความเปอร์เซ็นต์
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _quality.percentLabel,
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Sleep quality',
                            style: TextStyle(fontSize: 14, color: Colors.white70),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // การแสดงการ์ดรายละเอียด (เวลานอน / เวลาตื่น / ระยะเวลา / mood)
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _InfoCard(
                    title: 'Bedtime',
                    value: _details.bedtimeString,
                    icon: Icons.bedtime,
                  ),
                  _InfoCard(
                    title: 'Alarm',
                    value: _details.waketimeString,
                    icon: Icons.alarm,
                  ),
                  _InfoCard(
                    title: 'Sleep time',
                    value: _details.durationString,
                    icon: Icons.timer,
                  ),
                  GestureDetector(
                    onTap: _showMoodSelector,
                    child: _InfoCard(
                      title: 'Mood',
                      value: '${_mood.emoji}  ${_mood.label}',
                      icon: Icons.mood,
                      isClickable: true,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ปุ่มบันทึกข้อมูล
              ElevatedButton.icon(
                onPressed: () {
                  // บันทึกข้อมูลการนอนและ mood
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('บันทึกข้อมูลเรียบร้อยแล้ว!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                icon: const Icon(Icons.save),
                label: const Text('บันทึก'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurpleAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ฟังก์ชันแสดง dialog สำหรับเลือก mood
  void _showMoodSelector() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text(
            'เลือกอารมณ์ของคุณ',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (index) {
              final rating = index + 1;
              final mood = MoodRating(rating);
              final isSelected = _mood.rating == rating;
              
              return ListTile(
                leading: Text(
                  mood.emoji,
                  style: const TextStyle(fontSize: 24),
                ),
                title: Text(
                  mood.label,
                  style: TextStyle(
                    color: isSelected ? Colors.deepPurpleAccent : Colors.white,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                onTap: () {
                  setState(() {
                    _mood = mood;
                  });
                  Navigator.of(context).pop();
                },
                selected: isSelected,
                selectedTileColor: Colors.deepPurpleAccent.withOpacity(0.2),
              );
            }),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'ยกเลิก',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// พิลสำหรับแสดงวัน (simplified)
class _DayPill extends StatelessWidget {
  final String day;
  final bool selected;

  const _DayPill({required this.day, this.selected = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? Colors.deepPurpleAccent : Colors.white12,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        day,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}

/// การ์ดจิ๋วแสดงหัวข้อและค่า
class _InfoCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool isClickable;

  const _InfoCard({
    required this.title,
    required this.value,
    required this.icon,
    this.isClickable = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: (MediaQuery.of(context).size.width - 48) / 2, // 2 ต่อแถว
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isClickable ? Colors.white12 : Colors.white10,
        borderRadius: BorderRadius.circular(14),
        border: isClickable 
            ? Border.all(color: Colors.deepPurpleAccent.withOpacity(0.3), width: 1)
            : null,
      ),
      child: Row(
        children: [
          Icon(
            icon, 
            size: 28,
            color: isClickable ? Colors.deepPurpleAccent : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12, 
                    color: isClickable ? Colors.deepPurpleAccent : Colors.white70,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value, 
                  style: TextStyle(
                    fontSize: 16,
                    color: isClickable ? Colors.white : Colors.white,
                  ),
                ),
                if (isClickable) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'แตะเพื่อเปลี่ยน',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white60,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isClickable)
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.deepPurpleAccent,
            ),
        ],
      ),
    );
  }
}