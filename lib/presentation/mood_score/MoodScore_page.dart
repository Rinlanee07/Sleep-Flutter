// lib/pages/mood_score_page.dart
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../data/db_helper.dart';
import '../../models/sleep_session.dart';
import '../../models/morning_mood.dart';
import '../home_page/home_page.dart';

const Color _headerBg = Color(0xFFF2E8C4);
const Color _bgColor = Color(0xFF1A2B4F);
const Color _sliderTrack = Color(0xFFD8A0D8);
const Color _sliderThumb = Color(0xFFE1BEE7);

class MoodScorePage extends StatefulWidget {
  final DateTime? selectedDate;

  const MoodScorePage({super.key, this.selectedDate});

  @override
  State<MoodScorePage> createState() => _MoodScorePageState();
}

class _MoodScorePageState extends State<MoodScorePage> with TickerProviderStateMixin {
  late final DatabaseHelper _db = DatabaseHelper();
  SleepSession? _currentSession;
  int _moodValue = 3;
  bool _isLoading = true;
  bool _hasExistingMood = false;
  int? _existingMoodId;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.selectedDate ?? DateTime.now();
    _loadData();
  }

  Future<void> _loadData() async {
  if (!mounted) return;
  setState(() => _isLoading = true);

  try {
    final sessionMap = await _db.getSleepSessionByDate(_selectedDate);
    if (sessionMap != null) {
      _currentSession = SleepSession.fromMap(sessionMap);
      final moodMap = await _db.getMorningMoodBySessionId(_currentSession!.id!);
      if (moodMap != null) {
        final moodRecord = MorningMood.fromMap(moodMap);
        _moodValue = moodRecord.moodScore.clamp(1, 5);
        _hasExistingMood = true;
        _existingMoodId = moodRecord.id;
      } else {
        _moodValue = 3;
        _hasExistingMood = false;
        _existingMoodId = null;
      }
    } else {
      // สร้าง session ชั่วคราว (ยังไม่บันทึกลง DB)
      _currentSession = SleepSession(
        startTime: _selectedDate.subtract(const Duration(hours: 8)),
        endTime: _selectedDate,
        duration: 480,
        date: _selectedDate.toIso8601String().split('T')[0],
        createdAt: DateTime.now(),
      );
      _moodValue = 3;
      _hasExistingMood = false;
      _existingMoodId = null;
    }
  } catch (e, stack) {
    debugPrint('Failed to load mood data: $e\n$stack');
    // fallback
    _moodValue = 3;
    _hasExistingMood = false;
    _existingMoodId = null;
    _currentSession = null;
  }

  if (mounted) {
    setState(() => _isLoading = false);
  }
}

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: _bgColor,
        body: Center(
          child: CircularProgressIndicator(
            color: _sliderThumb,
            strokeWidth: 3,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _headerBg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _bgColor),
          onPressed: () {
            // ✅ ย้อนกลับไปหน้า Home โดยตรง
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const HomePage()), // 👈 แก้เป็นชื่อหน้า Home จริงของคุณ
              (route) => false,
            );
          },
        ),
        title: Text(
          'Sleep Mood',
          style: TextStyle(
            color: _bgColor,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Set ${_formatDate(_selectedDate)}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),

                _buildDayPicker(),
                const SizedBox(height: 28),

                Text(
                  'วันนี้\nตอนตื่นเช้า คุณรู้สึกยังไง?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 28),

                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildMoodLottie(_moodValue),
                        const SizedBox(height: 16),
                        Text(
                          _getMoodLabel(_moodValue),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _bgColor,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 36),

                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: _sliderTrack,
                    inactiveTrackColor: _sliderTrack.withOpacity(0.4),
                    thumbColor: _sliderThumb,
                    overlayColor: _sliderThumb.withOpacity(0.3),
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
                    trackHeight: 6,
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
                  ),
                  child: Slider(
                    value: _moodValue.toDouble(),
                    min: 1,
                    max: 5,
                    divisions: 4,
                    label: _getMoodLabel(_moodValue),
                    onChanged: (value) {
                      setState(() {
                        _moodValue = value.round();
                      });
                    },
                  ),
                ),

                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: _buildSliderLabel('ง่วงมาก')),
                    Flexible(child: _buildSliderLabel('ง่วง')),
                    Flexible(child: _buildSliderLabel('ไม่สดชื่น')),
                    Flexible(child: _buildSliderLabel('สดชื่น')),
                    Flexible(child: _buildSliderLabel('สดชื่นมากๆ')),
                  ],
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'เลื่อนเพื่อเลือกความรู้สึกตอนตื่นนอน',
                    style: TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                ),

                const SizedBox(height: 40),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saveMood,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _hasExistingMood ? _sliderThumb : Colors.white,
                      foregroundColor: _hasExistingMood ? _bgColor : _bgColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 2,
                      shadowColor: Colors.black,
                      animationDuration: const Duration(milliseconds: 200),
                    ),
                    child: Text(
                      _hasExistingMood ? 'แก้ไขอารมณ์' : 'บันทึกอารมณ์',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSliderLabel(String text) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: Colors.white70, fontSize: 12),
    );
  }

  Widget _buildDayPicker() {
    final today = _selectedDate;
    final days = List.generate(7, (i) {
      final day = today.subtract(Duration(days: 3 - i));
      return day;
    });

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(7, (index) {
        final day = days[index];
        final isSelected = day.year == _selectedDate.year && 
                           day.month == _selectedDate.month && 
                           day.day == _selectedDate.day;

        return GestureDetector(
          onTap: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => MoodScorePage(selectedDate: day),
              ),
            );
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.5),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
              border: Border.all(
                color: isSelected ? Colors.white : Colors.white.withOpacity(0.6),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Text(
              '${day.day}',
              style: TextStyle(
                color: isSelected ? _bgColor : Colors.white,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 15,
              ),
            ),
          ),
        );
      }),
    );
  }

  String _getLottieAssetPath(int rating) {
    switch (rating) {
      case 1: return 'assets/lottie/sleepymore.json';
      case 2: return 'assets/lottie/sleepy.json';
      case 3: return 'assets/lottie/angry.json';
      case 4: return 'assets/lottie/happy.json';
      case 5: return 'assets/lottie/happymore.json';
      default: return 'assets/lottie/happy.json';
    }
  }

  Widget _buildMoodLottie(int rating) {
    final assetPath = _getLottieAssetPath(rating);
    return SizedBox(
      width: 160,
      height: 160,
      child: Lottie.asset(
        assetPath,
        repeat: true,
        animate: true,
        fit: BoxFit.contain,
      ),
    );
  }

  String _getMoodLabel(int rating) {
    switch (rating) {
      case 1: return 'ตื่นมาง่วงมาก';
      case 2: return 'ตื่นมาง่วง';
      case 3: return 'ตื่นมาไม่สดชื่น';
      case 4: return 'ตื่นมาสดชื่น';
      case 5: return 'ตื่นมาสดชื่นมากๆ';
      default: return 'ไม่ทราบ';
    }
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _saveMood() async {
    SleepSession? existingSession = _currentSession;
    if (existingSession?.id == null) {
      existingSession = SleepSession(
        startTime: _selectedDate.subtract(const Duration(hours: 8)),
        endTime: _selectedDate,
        duration: 480,
        date: _selectedDate.toIso8601String().split('T')[0],
        createdAt: DateTime.now(),
      );
      final sessionId = await _db.insertSleepSession(existingSession.toMap());
      existingSession = existingSession.copyWith(id: sessionId);
    }

    final mood = MorningMood(
      id: _existingMoodId,
      sleepSessionId: existingSession!.id!,
      moodScore: _moodValue,
      recordedAt: DateTime.now(),
    );

    if (_hasExistingMood && _existingMoodId != null) {
      await _db.updateMorningMood(mood.toMap());
    } else {
      final newId = await _db.insertMorningMood(mood.toMap());
      if (mounted) {
        setState(() {
          _existingMoodId = newId;
          _hasExistingMood = true;
        });
      }
    }

    if (mounted) {
      // แสดง SnackBar ก่อนการ navigate
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_hasExistingMood ? 'แก้ไข' : 'บันทึก'}อารมณ์วันที่ ${_formatDate(_selectedDate)} เรียบร้อยแล้ว!',
            style: TextStyle(
              color: _bgColor,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          backgroundColor: Colors.white,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        ),
      );

      // ✅ แก้ไข: ไม่ pop ถ้าไม่มี route ให้ pop
      if (Navigator.canPop(context)) {
        Navigator.pop(context, true);
      } else {
        // ถ้าเปิดหน้านี้โดยตรง → ไปหน้า Calendar แทน
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
          (route) => false,
        );
      }
    }
  }
}

// --- Models (เหมือนเดิม) ---
class SleepDetails {
  final DateTime bedtime;
  final DateTime waketime;

  SleepDetails({required this.bedtime, required this.waketime});

  Duration get duration {
    DateTime start = bedtime;
    DateTime end = waketime;
    if (end.isBefore(start) || end.isAtSameMomentAs(start)) {
      end = end.add(const Duration(days: 1));
    }
    return end.difference(start);
  }

  String formatTime(DateTime t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String get bedtimeString => formatTime(bedtime);
  String get waketimeString => formatTime(waketime);

  String get durationString {
    final d = duration;
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return '${h}h ${m}m';
  }
}

class SleepQuality {
  final double percentage;
  SleepQuality(this.percentage) : assert(percentage >= 0 && percentage <= 100);
  String get percentLabel => '${percentage.toStringAsFixed(0)}%';
}

class MoodRating {
  final int rating;
  MoodRating(this.rating) : assert(rating >= 1 && rating <= 5);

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

class SleepManager {
  final SleepDetails details;
  SleepManager(this.details);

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
    final extra = (details.duration.inMinutes.remainder(60) / 60.0) * 2.0;
    pct = (pct + extra).clamp(0.0, 100.0);
    return SleepQuality(pct);
  }

  MoodRating suggestMood() {
    final q = computeQuality().percentage;
    if (q >= 90) return MoodRating(5);
    if (q >= 80) return MoodRating(4);
    if (q >= 60) return MoodRating(3);
    if (q >= 45) return MoodRating(2);
    return MoodRating(1);
  }
}