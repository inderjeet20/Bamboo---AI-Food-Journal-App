class NutritionItem {
  const NutritionItem({
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.sugar,
    required this.sodium,
  });

  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double sugar;
  final double sodium;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'fiber': fiber,
      'sugar': sugar,
      'sodium': sodium,
    };
  }

  factory NutritionItem.fromJson(Map<String, dynamic> json) {
    return NutritionItem(
      name: json['name'] as String? ?? '',
      calories: _toNumber(json['calories']),
      protein: _toNumber(json['protein']),
      carbs: _toNumber(json['carbs']),
      fat: _toNumber(json['fat']),
      fiber: _toNumber(json['fiber']),
      sugar: _toNumber(json['sugar']),
      sodium: _toNumber(json['sodium']),
    );
  }

  factory NutritionItem.fromModelJson(Map<String, dynamic> json) {
    return NutritionItem(
      name: json['name'] as String? ?? json['item'] as String? ?? 'Item',
      calories: _toNumber(json['calories']),
      protein: _toNumber(json['protein_g']),
      carbs: _toNumber(json['carbs_g']),
      fat: _toNumber(json['fat_g']),
      fiber: _toNumber(json['fiber_g']),
      sugar: _toNumber(json['sugar_g']),
      sodium: _toNumber(json['sodium_mg']),
    );
  }
}

class NutritionSnapshot {
  const NutritionSnapshot({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.sugar,
    required this.sodium,
    required this.summary,
    required this.confidence,
    required this.sourceCount,
    required this.items,
  });

  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double sugar;
  final double sodium;
  final String summary;
  final String confidence;
  final int sourceCount;
  final List<NutritionItem> items;

  static const NutritionSnapshot zero = NutritionSnapshot(
    calories: 0,
    protein: 0,
    carbs: 0,
    fat: 0,
    fiber: 0,
    sugar: 0,
    sodium: 0,
    summary: '',
    confidence: 'medium',
    sourceCount: 0,
    items: <NutritionItem>[],
  );

  Map<String, dynamic> toJson() {
    return {
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'fiber': fiber,
      'sugar': sugar,
      'sodium': sodium,
      'summary': summary,
      'confidence': confidence,
      'sourceCount': sourceCount,
      'items': items.map((item) => item.toJson()).toList(),
    };
  }

  factory NutritionSnapshot.fromJson(Map<String, dynamic> json) {
    return NutritionSnapshot(
      calories: _toNumber(json['calories']),
      protein: _toNumber(json['protein']),
      carbs: _toNumber(json['carbs']),
      fat: _toNumber(json['fat']),
      fiber: _toNumber(json['fiber']),
      sugar: _toNumber(json['sugar']),
      sodium: _toNumber(json['sodium']),
      summary: json['summary'] as String? ?? '',
      confidence: json['confidence'] as String? ?? 'medium',
      sourceCount: _toInt(json['sourceCount']),
      items: (json['items'] as List<dynamic>? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(NutritionItem.fromJson)
          .toList(),
    );
  }

  factory NutritionSnapshot.fromModelJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(NutritionItem.fromModelJson)
        .toList();

    final total = json['total'] as Map<String, dynamic>? ?? {};

    double calories = _toNumber(total['calories']);
    double protein = _toNumber(total['protein_g']);
    double carbs = _toNumber(total['carbs_g']);
    double fat = _toNumber(total['fat_g']);
    double fiber = _toNumber(total['fiber_g']);
    double sugar = _toNumber(total['sugar_g']);
    double sodium = _toNumber(total['sodium_mg']);

    if (items.isNotEmpty) {
      calories = calories == 0
          ? items.fold<double>(0, (sum, item) => sum + item.calories)
          : calories;
      protein = protein == 0
          ? items.fold<double>(0, (sum, item) => sum + item.protein)
          : protein;
      carbs = carbs == 0
          ? items.fold<double>(0, (sum, item) => sum + item.carbs)
          : carbs;
      fat = fat == 0 ? items.fold<double>(0, (sum, item) => sum + item.fat) : fat;
      fiber =
          fiber == 0 ? items.fold<double>(0, (sum, item) => sum + item.fiber) : fiber;
      sugar =
          sugar == 0 ? items.fold<double>(0, (sum, item) => sum + item.sugar) : sugar;
      sodium = sodium == 0
          ? items.fold<double>(0, (sum, item) => sum + item.sodium)
          : sodium;
    }

    return NutritionSnapshot(
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: fiber,
      sugar: sugar,
      sodium: sodium,
      summary: json['summary'] as String? ?? '',
      confidence: json['confidence'] as String? ?? 'medium',
      sourceCount: _toInt(json['sources_considered']) == 0
          ? items.length
          : _toInt(json['sources_considered']),
      items: items,
    );
  }

  static NutritionSnapshot sum(List<NutritionSnapshot> values) {
    double calories = 0;
    double protein = 0;
    double carbs = 0;
    double fat = 0;
    double fiber = 0;
    double sugar = 0;
    double sodium = 0;
    int sourceCount = 0;

    for (final value in values) {
      calories += value.calories;
      protein += value.protein;
      carbs += value.carbs;
      fat += value.fat;
      fiber += value.fiber;
      sugar += value.sugar;
      sodium += value.sodium;
      sourceCount += value.sourceCount;
    }

    return NutritionSnapshot(
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: fiber,
      sugar: sugar,
      sodium: sodium,
      summary: '',
      confidence: 'medium',
      sourceCount: sourceCount,
      items: const <NutritionItem>[],
    );
  }
}

double _toNumber(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value) ?? 0;
  }
  return 0;
}

int _toInt(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value) ?? 0;
  }
  return 0;
}
