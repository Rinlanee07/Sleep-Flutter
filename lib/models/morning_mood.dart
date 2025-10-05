// lib/models/morning_mood.dart
class MorningMood {
  final int? id;
  final int sleepSessionId;
  final int moodScore;
  final String? notes;
  final DateTime recordedAt;

  MorningMood({
    this.id,
    required this.sleepSessionId,
    required this.moodScore,
    this.notes,
    required this.recordedAt,
  });

  factory MorningMood.fromMap(Map<String, dynamic> map) {
    return MorningMood(
      id: map['id'] as int?,
      sleepSessionId: map['sleep_session_id'] as int,
      moodScore: map['mood_score'] as int,
      notes: map['notes'] as String?,
      recordedAt: DateTime.parse(map['recorded_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'sleep_session_id': sleepSessionId,
      'mood_score': moodScore,
      if (notes != null) 'notes': notes,
      'recorded_at': recordedAt.toIso8601String(),
    };
  }

  MorningMood copyWith({
    int? id,
    int? sleepSessionId,
    int? moodScore,
    String? notes,
    DateTime? recordedAt,
  }) {
    return MorningMood(
      id: id ?? this.id,
      sleepSessionId: sleepSessionId ?? this.sleepSessionId,
      moodScore: moodScore ?? this.moodScore,
      notes: notes ?? this.notes,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }
}
