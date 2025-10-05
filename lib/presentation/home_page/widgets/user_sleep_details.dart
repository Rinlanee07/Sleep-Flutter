import 'package:flutter/material.dart';
import '../../../data/db_helper.dart';

class UserSleepDetails extends StatefulWidget {
  final Color peachColor;

  const UserSleepDetails({
    super.key,
    required this.peachColor,
  });

  @override
  State<UserSleepDetails> createState() => _UserSleepDetailsState();
}

class _UserSleepDetailsState extends State<UserSleepDetails> {
  final DatabaseHelper _db = DatabaseHelper();
  
  bool _loading = true;
  Map<String, dynamic>? _latestSession;
  double _totalHours = 0;
  int _sleepScore = 0;
  int _deepSleepMinutes = 0;
  int _lightSleepMinutes = 0;
  int _awakeMinutes = 0;
  
  @override
  void initState() {
    super.initState();
    _loadLatestSleepData();
  }
  
  Future<void> _loadLatestSleepData() async {
    setState(() => _loading = true);
    
    try {
      final sessions = await _db.getSleepSessions();
      
      if (sessions.isNotEmpty) {
        final latest = sessions.first;
        
        setState(() {
          _latestSession = latest;
          _totalHours = ((latest['duration'] as int?) ?? 0) / 60.0;
          _sleepScore = (latest['sleep_score'] as int?) ?? 0;
          _deepSleepMinutes = (latest['total_deep_sleep'] as int?) ?? 0;
          _lightSleepMinutes = (latest['total_light_sleep'] as int?) ?? 0;
          
          // คำนวณเวลาตื่น
          final totalMinutes = (latest['duration'] as int?) ?? 0;
          _awakeMinutes = totalMinutes - _deepSleepMinutes - _lightSleepMinutes;
          if (_awakeMinutes < 0) _awakeMinutes = 0;
          
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      print('Error loading sleep details: $e');
      setState(() => _loading = false);
    }
  }
  
  // ประเมินคุณภาพการนอนตามจำนวนชั่วโมง
  SleepQualityAssessment _assessSleepQuality(double hours) {
    if (hours >= 8 && hours <= 9) {
      return SleepQualityAssessment(
        status: 'ยอดเยี่ยม! 🌟',
        description: 'คุณนอนหลับได้เวลาที่เหมาะสมสำหรับร่างกาย',
        color: const Color(0xFF4CAF50),
        icon: Icons.sentiment_very_satisfied,
      );
    } else if (hours >= 7 && hours < 8) {
      return SleepQualityAssessment(
        status: 'ดี ✨',
        description: 'คุณนอนหลับเพียงพอ แต่ควรเพิ่มอีกนิด',
        color: const Color(0xFF8BC34A),
        icon: Icons.sentiment_satisfied,
      );
    } else if (hours >= 6 && hours < 7) {
      return SleepQualityAssessment(
        status: 'ต้องปรับปรุง ⚠️',
        description: 'การนอนของคุณน้อยไป ควรนอนเพิ่ม 1-2 ชั่วโมง',
        color: const Color(0xFFFF9800),
        icon: Icons.sentiment_neutral,
      );
    } else if (hours < 6 && hours >= 4) {
      return SleepQualityAssessment(
        status: 'อยู่ในภาวะย่ำแย่ 😰',
        description: 'คุณนอนน้อยเกินไป! ร่างกายต้องการการพักผ่อนมากขึ้น',
        color: const Color(0xFFFF5722),
        icon: Icons.sentiment_dissatisfied,
      );
    } else if (hours < 4) {
      return SleepQualityAssessment(
        status: 'วิกฤต! 🚨',
        description: 'การนอนของคุณน้อยมาก อาจส่งผลร้ายต่อสุขภาพ',
        color: const Color(0xFFF44336),
        icon: Icons.sentiment_very_dissatisfied,
      );
    } else {
      // นอนมากกว่า 9 ชั่วโมง
      return SleepQualityAssessment(
        status: 'มากเกินไป 💤',
        description: 'คุณนอนมากเกินไป อาจทำให้เพลียและไม่กระปรี้กระเปร่า',
        color: const Color(0xFF2196F3),
        icon: Icons.sentiment_neutral,
      );
    }
  }
  
  String _formatMinutesToHoursMinutes(int minutes) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours > 0) {
      return '$hours ชม. $mins นาที';
    }
    return '$mins นาที';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      );
    }

    if (_latestSession == null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: widget.peachColor.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.bedtime_outlined,
              size: 60,
              color: Colors.white.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'ยังไม่มีข้อมูลการนอน',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.6),
                fontFamily: 'ComicSansMS',
              ),
            ),
          ],
        ),
      );
    }

    final assessment = _assessSleepQuality(_totalHours);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.15),
            Colors.white.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.peachColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // หัวข้อ
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'รายละเอียดการนอนล่าสุด',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontFamily: 'Caveat',
                ),
              ),
              Icon(
                Icons.nights_stay,
                color: widget.peachColor,
                size: 28,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // การประเมินคุณภาพการนอน (แสดงเด่น)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: assessment.color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: assessment.color.withOpacity(0.5),
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  assessment.icon,
                  color: assessment.color,
                  size: 40,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assessment.status,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: assessment.color,
                          fontFamily: 'ComicSansMS',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        assessment.description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // รายละเอียดข้อมูลการนอน
          Row(
            children: [
              Expanded(
                child: _DetailCard(
                  icon: Icons.access_time,
                  label: 'ชั่วโมงทั้งหมด',
                  value: '${_totalHours.toStringAsFixed(1)} ชม.',
                  color: const Color(0xFF2196F3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DetailCard(
                  icon: Icons.star,
                  label: 'คะแนนการนอน',
                  value: '$_sleepScore%',
                  color: const Color(0xFFFFC107),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DetailCard(
                  icon: Icons.bedtime,
                  label: 'นอนลึก',
                  value: _formatMinutesToHoursMinutes(_deepSleepMinutes),
                  color: const Color(0xFF9C27B0),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DetailCard(
                  icon: Icons.cloud,
                  label: 'นอนตื้น',
                  value: _formatMinutesToHoursMinutes(_lightSleepMinutes),
                  color: const Color(0xFF00BCD4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DetailCard(
                  icon: Icons.lightbulb_outline,
                  label: 'ตื่น/กระดุกตัว',
                  value: _formatMinutesToHoursMinutes(_awakeMinutes),
                  color: const Color(0xFFFF5722),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.tips_and_updates,
                        color: Color(0xFF4CAF50),
                        size: 24,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'แนะนำ\n7-9 ชม.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _DetailCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

class SleepQualityAssessment {
  final String status;
  final String description;
  final Color color;
  final IconData icon;

  SleepQualityAssessment({
    required this.status,
    required this.description,
    required this.color,
    required this.icon,
  });
}
