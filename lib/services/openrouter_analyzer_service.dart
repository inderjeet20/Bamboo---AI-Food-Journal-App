import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:intake_food_journal/models/nutrition_models.dart';
import 'package:intake_food_journal/models/user_profile.dart';

class TargetSuggestion {
  const TargetSuggestion({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.reasoning,
  });

  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final String reasoning;
}

class OpenRouterAnalyzerService {
  OpenRouterAnalyzerService({
    required this.apiKey,
    required this.models,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String apiKey;
  final List<String> models;
  final http.Client _client;

  Future<NutritionSnapshot> analyze(
    String noteText, {
    UserProfile? profile,
  }) async {
    final prompt =
        '''
You are a nutrition estimation assistant for a meal-journal app.
Analyze the user's food text and estimate calories, macros, and extra nutrients.
The summary must include a short goal-aware thought process tailored to the profile.
Respond as strict JSON only.

User profile context:
${_profileContext(profile)}

JSON schema:
{
  "summary": "2-3 sentence Bao thought process that explains estimate quality and how this meal aligns with the user's goal",
  "confidence": "low|medium|high",
  "sources_considered": 0,
  "total": {
    "calories": 0,
    "protein_g": 0,
    "carbs_g": 0,
    "fat_g": 0,
    "fiber_g": 0,
    "sugar_g": 0,
    "sodium_mg": 0
  },
  "items": [
    {
      "name": "item",
      "calories": 0,
      "protein_g": 0,
      "carbs_g": 0,
      "fat_g": 0,
      "fiber_g": 0,
      "sugar_g": 0,
      "sodium_mg": 0
    }
  ]
}

Food text:
$noteText
''';

    String? lastError;
    for (final model in models) {
      try {
        return await _runModel(model, prompt);
      } catch (error) {
        lastError = '$error';
      }
    }

    throw Exception(lastError ?? 'OpenRouter analysis failed.');
  }

  Future<TargetSuggestion> recommendTargets({
    required int age,
    required double heightCm,
    required double weightKg,
    required double goalWeightKg,
    required String gender,
  }) async {
    final prompt =
        '''
You are a professional nutrition planner.
Given the user's profile and goal weight, estimate daily calories and macros.
Return strict JSON only.

JSON schema:
{
  "calories": 0,
  "protein_g": 0,
  "carbs_g": 0,
  "fat_g": 0,
  "reasoning": "short practical explanation"
}

Rules:
- Prioritize realistic and sustainable targets.
- Use maintain targets when goal weight is effectively equal to current weight.
- Keep calories between 1200 and 4500.

User profile:
- age: $age
- height_cm: ${heightCm.toStringAsFixed(1)}
- weight_kg: ${weightKg.toStringAsFixed(1)}
- goal_weight_kg: ${goalWeightKg.toStringAsFixed(1)}
- gender: $gender
''';

    String? lastError;
    for (final model in models) {
      try {
        final response = await _runModelRaw(model, prompt);
        return TargetSuggestion(
          calories: _toInt(response['calories']).clamp(1200, 4500),
          protein: _toNumber(response['protein_g']).clamp(20, 350).toDouble(),
          carbs: _toNumber(response['carbs_g']).clamp(40, 650).toDouble(),
          fat: _toNumber(response['fat_g']).clamp(20, 220).toDouble(),
          reasoning:
              (response['reasoning'] as String?)?.trim().isNotEmpty == true
              ? response['reasoning'] as String
              : 'AI-based nutrition target estimate.',
        );
      } catch (error) {
        lastError = '$error';
      }
    }

    throw Exception(lastError ?? 'OpenRouter target recommendation failed.');
  }

  String _profileContext(UserProfile? profile) {
    if (profile == null) {
      return 'No profile available. Use neutral guidance.';
    }

    return 'Goal=${profile.goalType}; Calories=${profile.goalCalories}; '
        'Protein=${profile.goalProtein.toStringAsFixed(0)}g; '
        'Carbs=${profile.goalCarbs.toStringAsFixed(0)}g; '
        'Fat=${profile.goalFat.toStringAsFixed(0)}g; '
        'Age=${profile.age}; Gender=${profile.gender}; '
        'Height=${profile.heightCm.toStringAsFixed(0)}cm; '
        'Weight=${profile.weightKg.toStringAsFixed(0)}kg; '
        'GoalWeight=${profile.goalWeightKg.toStringAsFixed(1)}kg.';
  }

  Future<NutritionSnapshot> _runModel(String model, String prompt) async {
    final map = await _runModelRaw(model, prompt);
    return NutritionSnapshot.fromModelJson(map);
  }

  Future<Map<String, dynamic>> _runModelRaw(String model, String prompt) async {
    final response = await _client.post(
      Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
        'HTTP-Referer': 'https://intake.local',
        'X-Title': 'Bamboo',
      },
      body: jsonEncode({
        'model': model,
        'temperature': 0.2,
        'messages': [
          {
            'role': 'system',
            'content': 'Return only valid JSON. Never return markdown.',
          },
          {'role': 'user', 'content': prompt},
        ],
      }),
    );

    final body = utf8.decode(response.bodyBytes);
    if (response.statusCode != 200) {
      throw Exception(_extractApiError(body));
    }

    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final text = _extractText(decoded);
    final jsonBlock = _extractJsonBlock(text);
    return jsonDecode(jsonBlock) as Map<String, dynamic>;
  }

  String _extractApiError(String body) {
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final error = decoded['error'] as Map<String, dynamic>?;
      return error?['message'] as String? ?? 'Unknown OpenRouter error';
    } catch (_) {
      return 'OpenRouter request failed';
    }
  }

  String _extractText(Map<String, dynamic> decoded) {
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('No choices returned by model.');
    }

    final first = choices.first as Map<String, dynamic>;
    final message = first['message'] as Map<String, dynamic>?;
    final content = message?['content'];

    if (content is String && content.trim().isNotEmpty) {
      return content;
    }

    if (content is List<dynamic>) {
      for (final part in content.whereType<Map<String, dynamic>>()) {
        final value = part['text'] as String?;
        if (value != null && value.trim().isNotEmpty) {
          return value;
        }
      }
    }

    throw Exception('Model returned empty content.');
  }

  String _extractJsonBlock(String rawText) {
    final trimmed = rawText.trim();
    final start = trimmed.indexOf('{');
    final end = trimmed.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) {
      throw Exception('Model output was not valid JSON.');
    }
    return trimmed.substring(start, end + 1);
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

  double _toNumber(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? 0;
    }
    return 0;
  }

  void dispose() {
    _client.close();
  }
}
