class UserProfile {
  const UserProfile({
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.goalWeightKg,
    required this.gender,
    required this.goalCalories,
    required this.goalProtein,
    required this.goalCarbs,
    required this.goalFat,
    this.goalType = 'Maintain',
  });

  final int age;
  final double heightCm;
  final double weightKg;
  final double goalWeightKg;
  final String gender;
  final int goalCalories;
  final double goalProtein;
  final double goalCarbs;
  final double goalFat;
  final String goalType;

  static const UserProfile defaults = UserProfile(
    age: 25,
    heightCm: 170,
    weightKg: 70,
    goalWeightKg: 70,
    gender: 'Prefer not to say',
    goalCalories: 2000,
    goalProtein: 120,
    goalCarbs: 220,
    goalFat: 65,
    goalType: 'Maintain',
  );

  UserProfile copyWith({
    int? age,
    double? heightCm,
    double? weightKg,
    double? goalWeightKg,
    String? gender,
    int? goalCalories,
    double? goalProtein,
    double? goalCarbs,
    double? goalFat,
    String? goalType,
  }) {
    return UserProfile(
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      goalWeightKg: goalWeightKg ?? this.goalWeightKg,
      gender: gender ?? this.gender,
      goalCalories: goalCalories ?? this.goalCalories,
      goalProtein: goalProtein ?? this.goalProtein,
      goalCarbs: goalCarbs ?? this.goalCarbs,
      goalFat: goalFat ?? this.goalFat,
      goalType: goalType ?? this.goalType,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'age': age,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'goalWeightKg': goalWeightKg,
      'gender': gender,
      'goalCalories': goalCalories,
      'goalProtein': goalProtein,
      'goalCarbs': goalCarbs,
      'goalFat': goalFat,
      'goalType': goalType,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final weightKg = _toDouble(json['weightKg'], 70);
    final goalType = _normalizeGoalType(json['goalType'] as String?);
    final hasGoalWeight = json.containsKey('goalWeightKg');

    return UserProfile(
      age: _toInt(json['age'], 25),
      heightCm: _toDouble(json['heightCm'], 170),
      weightKg: weightKg,
      goalWeightKg: hasGoalWeight
          ? _toDouble(json['goalWeightKg'], weightKg)
          : _fallbackGoalWeight(weightKg, goalType),
      gender: (json['gender'] as String?)?.trim().isNotEmpty == true
          ? json['gender'] as String
          : 'Prefer not to say',
      goalCalories: _toInt(json['goalCalories'], 2000),
      goalProtein: _toDouble(json['goalProtein'], 120),
      goalCarbs: _toDouble(json['goalCarbs'], 220),
      goalFat: _toDouble(json['goalFat'], 65),
      goalType: goalType,
    );
  }
}

double _fallbackGoalWeight(double currentWeight, String goalType) {
  if (goalType == 'Lose') {
    return (currentWeight - 2).clamp(25, 300).toDouble();
  }
  if (goalType == 'Gain') {
    return (currentWeight + 2).clamp(25, 300).toDouble();
  }
  return currentWeight;
}

String _normalizeGoalType(String? value) {
  final normalized = (value ?? '').trim().toLowerCase();
  if (normalized == 'lose') {
    return 'Lose';
  }
  if (normalized == 'gain') {
    return 'Gain';
  }
  return 'Maintain';
}

int _toInt(dynamic value, int fallback) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value) ?? fallback;
  }
  return fallback;
}

double _toDouble(dynamic value, double fallback) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value) ?? fallback;
  }
  return fallback;
}
