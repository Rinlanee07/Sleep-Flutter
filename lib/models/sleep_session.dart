// lib/models/sleep_session.dart
class SleepSession {
  final int? id;
  final int? sleepGoalId;
  final DateTime startTime;
  final DateTime endTime;
  final int duration; // minutes
  final int? sleepQuality;
  final String date;
  final int? totalDeepSleep;
  final int? totalLightSleep;
  final double? sleepEfficiency;
  final int? sleepScore;
  final DateTime createdAt;

  SleepSession({
    this.id,
    this.sleepGoalId,
    required this.startTime,
    required this.endTime,
    required this.duration,
    this.sleepQuality,
    required this.date,
    this.totalDeepSleep,
    this.totalLightSleep,
    this.sleepEfficiency,
    this.sleepScore,
    required this.createdAt,
  });

  factory SleepSession.fromMap(Map<String, dynamic> map) {
    return SleepSession(
      id: map['id'] as int?,
      sleepGoalId: map['sleep_goal_id'] as int?,
      startTime: DateTime.parse(map['start_time'] as String),
      endTime: DateTime.parse(map['end_time'] as String),
      duration: map['duration'] as int,
      sleepQuality: map['sleep_quality'] as int?,
      date: map['date'] as String,
      totalDeepSleep: map['total_deep_sleep'] as int?,
      totalLightSleep: map['total_light_sleep'] as int?,
      sleepEfficiency: map['sleep_efficiency'] != null 
          ? (map['sleep_efficiency'] as num).toDouble() 
          : null,
      sleepScore: map['sleep_score'] as int?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (sleepGoalId != null) 'sleep_goal_id': sleepGoalId,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'duration': duration,
      if (sleepQuality != null) 'sleep_quality': sleepQuality,
      'date': date,
      if (totalDeepSleep != null) 'total_deep_sleep': totalDeepSleep,
      if (totalLightSleep != null) 'total_light_sleep': totalLightSleep,
      if (sleepEfficiency != null) 'sleep_efficiency': sleepEfficiency,
      if (sleepScore != null) 'sleep_score': sleepScore,
      'created_at': createdAt.toIso8601String(),
    };
  }

  SleepSession copyWith({
    int? id,
    int? sleepGoalId,
    DateTime? startTime,
    DateTime? endTime,
    int? duration,
    int? sleepQuality,
    String? date,
    int? totalDeepSleep,
    int? totalLightSleep,
    double? sleepEfficiency,
    int? sleepScore,
    DateTime? createdAt,
  }) {
    return SleepSession(
      id: id ?? this.id,
      sleepGoalId: sleepGoalId ?? this.sleepGoalId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      duration: duration ?? this.duration,
      sleepQuality: sleepQuality ?? this.sleepQuality,
      date: date ?? this.date,
      totalDeepSleep: totalDeepSleep ?? this.totalDeepSleep,
      totalLightSleep: totalLightSleep ?? this.totalLightSleep,
      sleepEfficiency: sleepEfficiency ?? this.sleepEfficiency,
      sleepScore: sleepScore ?? this.sleepScore,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
