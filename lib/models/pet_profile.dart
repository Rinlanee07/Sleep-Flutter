// lib/models/pet_profile.dart
class PetProfile {
  final int? id;
  final String name;
  final String species;
  final String gender;
  final String dateOfBirth;
  final int happinessLevel;
  final String petAsset;

  PetProfile({
    this.id,
    required this.name,
    required this.species,
    required this.gender,
    required this.dateOfBirth,
    required this.happinessLevel,
    required this.petAsset,
  });

  factory PetProfile.fromMap(Map<String, dynamic> map) {
    return PetProfile(
      id: map['id'] as int?,
      name: map['name'] as String,
      species: map['species'] as String,
      gender: map['gender'] as String,
      dateOfBirth: map['date_of_birth'] as String,
      happinessLevel: map['happiness_level'] as int,
      petAsset: map['pet_asset'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'species': species,
      'gender': gender,
      'date_of_birth': dateOfBirth,
      'happiness_level': happinessLevel,
      'pet_asset': petAsset,
    };
  }

  PetProfile copyWith({
    int? id,
    String? name,
    String? species,
    String? gender,
    String? dateOfBirth,
    int? happinessLevel,
    String? petAsset,
  }) {
    return PetProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      species: species ?? this.species,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      happinessLevel: happinessLevel ?? this.happinessLevel,
      petAsset: petAsset ?? this.petAsset,
    );
  }
}

// Helper function สำหรับดึงข้อมูล pet จาก asset name
PetData getPetByAsset(String asset) {
  switch (asset) {
    case 'cat':
      return PetData(
        name: 'แมว',
        lottieFile: 'cat_happy.json',
        emoji: '🐱',
      );
    case 'dog':
      return PetData(
        name: 'หมา',
        lottieFile: 'dog_happy.json',
        emoji: '🐶',
      );
    case 'rabbit':
      return PetData(
        name: 'กระต่าย',
        lottieFile: 'rabbit_happy.json',
        emoji: '🐰',
      );
    case 'chicken':
      return PetData(
        name: 'ไก่',
        lottieFile: 'chicken_happy.json',
        emoji: '🐔',
      );
    default:
      return PetData(
        name: 'แมว',
        lottieFile: 'cat_happy.json',
        emoji: '🐱',
      );
  }
}

class PetData {
  final String name;
  final String lottieFile;
  final String emoji;

  PetData({
    required this.name,
    required this.lottieFile,
    required this.emoji,
  });
}
