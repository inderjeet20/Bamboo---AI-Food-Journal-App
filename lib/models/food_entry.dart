import 'package:intake_food_journal/models/nutrition_models.dart';

class FoodEntry {
  const FoodEntry({
    required this.id,
    required this.text,
    required this.createdAt,
    required this.isSavedMeal,
    required this.isAnalyzing,
    required this.errorMessage,
    required this.analysis,
  });

  final String id;
  final String text;
  final DateTime createdAt;
  final bool isSavedMeal;
  final bool isAnalyzing;
  final String? errorMessage;
  final NutritionSnapshot? analysis;

  bool get hasText => text.trim().isNotEmpty;

  FoodEntry copyWith({
    String? text,
    DateTime? createdAt,
    bool? isSavedMeal,
    bool? isAnalyzing,
    String? errorMessage,
    bool clearError = false,
    NutritionSnapshot? analysis,
    bool clearAnalysis = false,
  }) {
    return FoodEntry(
      id: id,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      isSavedMeal: isSavedMeal ?? this.isSavedMeal,
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      analysis: clearAnalysis ? null : (analysis ?? this.analysis),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'createdAt': createdAt.toIso8601String(),
      'isSavedMeal': isSavedMeal,
      'isAnalyzing': isAnalyzing,
      'errorMessage': errorMessage,
      'analysis': analysis?.toJson(),
    };
  }

  factory FoodEntry.fromJson(Map<String, dynamic> json) {
    final analysisJson = json['analysis'];
    return FoodEntry(
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      isSavedMeal: json['isSavedMeal'] as bool? ?? false,
      isAnalyzing: json['isAnalyzing'] as bool? ?? false,
      errorMessage: json['errorMessage'] as String?,
      analysis: analysisJson is Map<String, dynamic>
          ? NutritionSnapshot.fromJson(analysisJson)
          : null,
    );
  }
}
