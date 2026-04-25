import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intake_food_journal/models/food_entry.dart';
import 'package:intake_food_journal/models/nutrition_models.dart';
import 'package:intake_food_journal/models/user_profile.dart';
import 'package:intake_food_journal/services/firestore_sync_service.dart';
import 'package:intake_food_journal/services/local_storage_service.dart';
import 'package:intake_food_journal/services/openrouter_analyzer_service.dart';

class JournalController extends ChangeNotifier {
  JournalController({
    required LocalStorageService storage,
    required OpenRouterAnalyzerService analyzer,
    FirestoreSyncService? cloudSync,
  }) : _storage = storage,
       _analyzer = analyzer,
       _cloudSync = cloudSync;

  final LocalStorageService _storage;
  final OpenRouterAnalyzerService _analyzer;
  final FirestoreSyncService? _cloudSync;

  final Map<String, TextEditingController> _rowControllers =
      <String, TextEditingController>{};

  List<FoodEntry> _entries = <FoodEntry>[];
  DateTime selectedDate = DateUtils.dateOnly(DateTime.now());
  bool ready = false;
  bool isProEnabled = false;
  bool isDarkMode = false;
  bool swipeActionsEnabled = true;
  bool profileSetupDone = false;
  UserProfile profile = UserProfile.defaults;

  Timer? _persistTimer;
  String? _cloudUserId;

  List<FoodEntry> get entries => _entries;

  Future<void> initialize() async {
    final loadedEntries = await _storage.loadEntries();
    final loadedProMode = await _storage.loadProMode();
    final loadedDarkMode = await _storage.loadDarkMode();
    final loadedSwipeActions = await _storage.loadSwipeActionsEnabled();
    final loadedProfile = await _storage.loadUserProfile();
    final loadedProfileSetup = await _storage.loadProfileSetupDone();

    _entries = loadedEntries;
    isProEnabled = loadedProMode;
    isDarkMode = loadedDarkMode;
    swipeActionsEnabled = loadedSwipeActions;
    profile = loadedProfile;
    profileSetupDone = loadedProfileSetup;
    _ensureDraftRowForSelectedDate();

    ready = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _persistTimer?.cancel();
    for (final controller in _rowControllers.values) {
      controller.dispose();
    }
    _analyzer.dispose();
    super.dispose();
  }

  List<FoodEntry> entriesForSelectedDate() {
    final result = _entries
        .where((entry) => DateUtils.isSameDay(entry.createdAt, selectedDate))
        .toList();
    result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return result;
  }

  List<FoodEntry> analyzedEntriesForSelectedDate() {
    return entriesForSelectedDate()
        .where(
          (entry) =>
              entry.hasText && entry.analysis != null && !entry.isAnalyzing,
        )
        .toList();
  }

  NutritionSnapshot totalsForSelectedDate() {
    final values = analyzedEntriesForSelectedDate()
        .map((entry) => entry.analysis!)
        .toList();
    return NutritionSnapshot.sum(values);
  }

  bool get needsProfileSetup => !profileSetupDone;

  List<FoodEntry> savedMeals({String search = ''}) {
    final query = search.trim().toLowerCase();
    final dedupe = <String, FoodEntry>{};

    for (final entry in _entries.where(
      (item) => item.isSavedMeal && item.hasText,
    )) {
      final key = entry.text.trim().toLowerCase();
      if (key.isEmpty) {
        continue;
      }
      final current = dedupe[key];
      if (current == null || current.createdAt.isBefore(entry.createdAt)) {
        dedupe[key] = entry;
      }
    }

    final list = dedupe.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (query.isEmpty) {
      return list;
    }
    return list
        .where((entry) => entry.text.toLowerCase().contains(query))
        .toList();
  }

  TextEditingController controllerForEntry(FoodEntry entry) {
    final existing = _rowControllers[entry.id];
    if (existing != null) {
      if (existing.text != entry.text) {
        existing.text = entry.text;
        existing.selection = TextSelection.collapsed(
          offset: existing.text.length,
        );
      }
      return existing;
    }

    final controller = TextEditingController(text: entry.text);
    _rowControllers[entry.id] = controller;
    return controller;
  }

  void onEntryChanged(FoodEntry entry, String nextValue) {
    final index = _entries.indexWhere((item) => item.id == entry.id);
    if (index == -1) {
      return;
    }

    final current = _entries[index];
    final hadDerivedData =
        current.analysis != null ||
        current.errorMessage != null ||
        current.isAnalyzing;

    _entries[index] = current.copyWith(
      text: nextValue,
      isAnalyzing: false,
      clearError: true,
      clearAnalysis: true,
    );

    if (hadDerivedData) {
      notifyListeners();
    }

    _queuePersist();
  }

  Future<void> submitEntry(String entryId) async {
    final index = _entries.indexWhere((item) => item.id == entryId);
    if (index == -1) {
      return;
    }

    final current = _entries[index];
    if (current.text.trim().isEmpty) {
      return;
    }

    await _analyzeEntry(entryId);
    _ensureDraftRowForSelectedDate();
    notifyListeners();
    _queuePersist();
  }

  Future<void> retryAnalysis(String entryId) async {
    await _analyzeEntry(entryId);
  }

  Future<void> restoreEntry(FoodEntry entry) async {
    var restored = entry;
    if (_entries.any((item) => item.id == entry.id)) {
      restored = FoodEntry(
        id: _newId(),
        text: entry.text,
        createdAt: DateTime.now(),
        isSavedMeal: entry.isSavedMeal,
        isAnalyzing: false,
        errorMessage: null,
        analysis: entry.analysis,
      );
    }

    _entries.add(restored);
    _ensureDraftRowForSelectedDate();
    notifyListeners();
    _queuePersist();
  }

  Future<void> deleteEntry(String entryId) async {
    _rowControllers.remove(entryId)?.dispose();
    _entries.removeWhere((entry) => entry.id == entryId);
    _ensureDraftRowForSelectedDate();
    notifyListeners();
    _queuePersist();
  }

  Future<void> toggleSaved(String entryId) async {
    final index = _entries.indexWhere((item) => item.id == entryId);
    if (index == -1) {
      return;
    }
    _entries[index] = _entries[index].copyWith(
      isSavedMeal: !_entries[index].isSavedMeal,
    );
    notifyListeners();
    _queuePersist();
  }

  Future<void> deleteSavedMeal(String textKey) async {
    final normalized = textKey.trim().toLowerCase();
    if (normalized.isEmpty) {
      return;
    }

    bool changed = false;
    for (int i = 0; i < _entries.length; i++) {
      final current = _entries[i];
      if (current.text.trim().toLowerCase() == normalized &&
          current.isSavedMeal) {
        _entries[i] = current.copyWith(isSavedMeal: false);
        changed = true;
      }
    }

    if (changed) {
      notifyListeners();
      _queuePersist();
    }
  }

  Future<void> addSavedMealToToday(FoodEntry meal) async {
    _entries.add(
      FoodEntry(
        id: _newId(),
        text: meal.text,
        createdAt: DateTime.now(),
        isSavedMeal: false,
        isAnalyzing: false,
        errorMessage: null,
        analysis: meal.analysis,
      ),
    );
    selectedDate = DateUtils.dateOnly(DateTime.now());
    _ensureDraftRowForSelectedDate();
    notifyListeners();
    _queuePersist();
  }

  Future<void> setSelectedDate(DateTime value) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final normalized = DateUtils.dateOnly(value);
    selectedDate = normalized.isAfter(today) ? today : normalized;
    _ensureDraftRowForSelectedDate();
    notifyListeners();
    await _pushCloudState();
  }

  Future<void> setProMode(bool enabled) async {
    isProEnabled = enabled;
    notifyListeners();
    await _storage.saveProMode(enabled);
    await _pushCloudState();
  }

  Future<void> setDarkMode(bool enabled) async {
    isDarkMode = enabled;
    notifyListeners();
    await _storage.saveDarkMode(enabled);
    await _pushCloudState();
  }

  Future<void> setSwipeActionsEnabled(bool enabled) async {
    swipeActionsEnabled = enabled;
    notifyListeners();
    await _storage.saveSwipeActionsEnabled(enabled);
    await _pushCloudState();
  }

  Future<void> saveProfile(UserProfile updatedProfile) async {
    profile = updatedProfile;
    profileSetupDone = true;
    notifyListeners();
    await _storage.saveUserProfile(updatedProfile);
    await _storage.saveProfileSetupDone(true);
    await _pushCloudState();
  }

  Future<TargetSuggestion> suggestTargets({
    required int age,
    required double heightCm,
    required double weightKg,
    required double goalWeightKg,
    required String gender,
  }) async {
    try {
      return await _analyzer.recommendTargets(
        age: age,
        heightCm: heightCm,
        weightKg: weightKg,
        goalWeightKg: goalWeightKg,
        gender: gender,
      );
    } catch (_) {
      return _fallbackTargets(
        age: age,
        heightCm: heightCm,
        weightKg: weightKg,
        goalWeightKg: goalWeightKg,
        gender: gender,
      );
    }
  }

  Future<void> attachCloudUser(String userId) async {
    _cloudUserId = userId;
    if (_cloudSync == null) {
      return;
    }

    try {
      final state = await _cloudSync.fetchState(userId);
      if (state == null) {
        await _pushCloudState();
        return;
      }

      _applyCloudState(state);
      notifyListeners();
      _queuePersist();
    } catch (_) {
      // Keep local state if cloud fetch fails.
    }
  }

  void detachCloudUser() {
    _cloudUserId = null;
  }

  String? preferredCursorEntryIdForSelectedDate() {
    final rows = entriesForSelectedDate();
    if (rows.isEmpty) {
      return null;
    }

    final draft = rows.firstWhere(
      (entry) => entry.text.trim().isEmpty,
      orElse: () => rows.last,
    );
    return draft.id;
  }

  int get streakCount {
    final today = DateUtils.dateOnly(DateTime.now());
    final loggedDays = _loggedDaysSet();
    if (loggedDays.isEmpty) {
      return 0;
    }

    int streak = 0;
    var cursor = today;
    while (loggedDays.contains(_dateKey(cursor))) {
      streak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Set<DateTime> get loggedDates {
    final set = <DateTime>{};
    for (final entry in _entries) {
      if (!entry.hasText) {
        continue;
      }
      set.add(DateUtils.dateOnly(entry.createdAt));
    }
    return set;
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${_entries.length + 1}';

  bool _ensureDraftRowForSelectedDate() {
    bool changed = false;

    final dayEntries = _entries
        .where((entry) => DateUtils.isSameDay(entry.createdAt, selectedDate))
        .toList(growable: false);

    final emptyEntries = dayEntries
        .where((entry) => entry.text.trim().isEmpty)
        .toList(growable: false);

    if (emptyEntries.isEmpty) {
      _entries.add(
        FoodEntry(
          id: _newId(),
          text: '',
          createdAt: _nextTimestampForSelectedDate(),
          isSavedMeal: false,
          isAnalyzing: false,
          errorMessage: null,
          analysis: null,
        ),
      );
      return true;
    }

    final keptDraft = emptyEntries.reduce(
      (a, b) => a.createdAt.isAfter(b.createdAt) ? a : b,
    );

    final removedIds = emptyEntries
        .where((entry) => entry.id != keptDraft.id)
        .map((entry) => entry.id)
        .toSet();

    if (removedIds.isNotEmpty) {
      changed = true;
      _entries.removeWhere((entry) => removedIds.contains(entry.id));
      for (final id in removedIds) {
        _rowControllers.remove(id)?.dispose();
      }
    }

    final latestInDay = _latestTimestampForSelectedDate();
    final keptIndex = _entries.indexWhere((entry) => entry.id == keptDraft.id);
    if (keptIndex != -1 &&
        _entries[keptIndex].createdAt.isBefore(latestInDay)) {
      changed = true;
      _entries[keptIndex] = _entries[keptIndex].copyWith(
        createdAt: latestInDay.add(const Duration(milliseconds: 1)),
      );
    }

    return changed;
  }

  DateTime _latestTimestampForSelectedDate() {
    final dayStart = DateUtils.dateOnly(selectedDate);
    DateTime latest = dayStart;
    for (final entry in _entries) {
      if (!DateUtils.isSameDay(entry.createdAt, selectedDate)) {
        continue;
      }
      if (entry.createdAt.isAfter(latest)) {
        latest = entry.createdAt;
      }
    }
    return latest;
  }

  DateTime _nextTimestampForSelectedDate() {
    final latest = _latestTimestampForSelectedDate();
    if (!DateUtils.isSameDay(latest, selectedDate)) {
      final dayStart = DateUtils.dateOnly(selectedDate);
      return dayStart.add(const Duration(hours: 12));
    }
    return latest.add(const Duration(milliseconds: 1));
  }

  Future<void> _analyzeEntry(String entryId) async {
    final index = _entries.indexWhere((item) => item.id == entryId);
    if (index == -1) {
      return;
    }

    final current = _entries[index];
    final text = current.text.trim();
    if (text.isEmpty) {
      return;
    }

    _entries[index] = current.copyWith(isAnalyzing: true, clearError: true);
    notifyListeners();

    try {
      final snapshot = await _analyzer.analyze(text, profile: profile);
      final latest = _entries.indexWhere((item) => item.id == entryId);
      if (latest == -1) {
        return;
      }

      // Avoid showing stale results when text changed while request was in flight.
      if (_entries[latest].text.trim() != text) {
        _entries[latest] = _entries[latest].copyWith(
          isAnalyzing: false,
          clearError: true,
        );
      } else {
        _entries[latest] = _entries[latest].copyWith(
          isAnalyzing: false,
          analysis: snapshot,
          clearError: true,
        );
      }
    } catch (error) {
      final latest = _entries.indexWhere((item) => item.id == entryId);
      if (latest != -1) {
        _entries[latest] = _entries[latest].copyWith(
          isAnalyzing: false,
          errorMessage: '$error',
        );
      }
    }

    notifyListeners();
    _queuePersist();
  }

  TargetSuggestion _fallbackTargets({
    required int age,
    required double heightCm,
    required double weightKg,
    required double goalWeightKg,
    required String gender,
  }) {
    final isMale = gender.toLowerCase() == 'male';
    final bmr = isMale
        ? (10 * weightKg) + (6.25 * heightCm) - (5 * age) + 5
        : (10 * weightKg) + (6.25 * heightCm) - (5 * age) - 161;

    final tdee = bmr * 1.4;
    const epsilon = 0.2;

    int calories = tdee.round();
    if (goalWeightKg < weightKg - epsilon) {
      calories -= 300;
    } else if (goalWeightKg > weightKg + epsilon) {
      calories += 300;
    }

    calories = calories.clamp(1200, 4500);

    final protein = (weightKg * 1.8).clamp(60, 240).toDouble();
    final fat = (calories * 0.27 / 9).clamp(35, 140).toDouble();
    final carbs = ((calories - (protein * 4) - (fat * 9)) / 4)
        .clamp(80, 600)
        .toDouble();

    return TargetSuggestion(
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      reasoning: 'Fallback estimate based on your body profile and goal.',
    );
  }

  void _applyCloudState(Map<String, dynamic> state) {
    for (final controller in _rowControllers.values) {
      controller.dispose();
    }
    _rowControllers.clear();

    final cloudEntries = (state['entries'] as List<dynamic>? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(FoodEntry.fromJson)
        .toList();

    final cloudProfileRaw = state['profile'];
    final cloudProfile = cloudProfileRaw is Map<String, dynamic>
        ? UserProfile.fromJson(cloudProfileRaw)
        : profile;

    _entries = cloudEntries;
    profile = cloudProfile;
    profileSetupDone = state['profileSetupDone'] as bool? ?? profileSetupDone;
    isDarkMode = state['isDarkMode'] as bool? ?? isDarkMode;
    isProEnabled = state['isProEnabled'] as bool? ?? isProEnabled;
    swipeActionsEnabled =
        state['swipeActionsEnabled'] as bool? ?? swipeActionsEnabled;

    final selected = state['selectedDate'] as String?;
    if (selected != null) {
      selectedDate = DateUtils.dateOnly(
        DateTime.tryParse(selected) ?? DateTime.now(),
      );
    }

    _ensureDraftRowForSelectedDate();
  }

  Map<String, dynamic> _buildCloudState() {
    return {
      'entries': _entries.map((entry) => entry.toJson()).toList(),
      'profile': profile.toJson(),
      'profileSetupDone': profileSetupDone,
      'isDarkMode': isDarkMode,
      'isProEnabled': isProEnabled,
      'swipeActionsEnabled': swipeActionsEnabled,
      'selectedDate': selectedDate.toIso8601String(),
    };
  }

  Future<void> _pushCloudState() async {
    if (_cloudSync == null || _cloudUserId == null) {
      return;
    }

    try {
      await _cloudSync.saveState(_cloudUserId!, _buildCloudState());
    } catch (_) {
      // Keep local app behavior even if cloud sync fails.
    }
  }

  void _queuePersist() {
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 600), () async {
      await _storage.saveEntries(_entries);
      await _pushCloudState();
    });
  }

  Set<String> _loggedDaysSet() {
    final set = <String>{};
    for (final entry in _entries) {
      if (entry.text.trim().isEmpty) {
        continue;
      }
      set.add(_dateKey(entry.createdAt));
    }
    return set;
  }

  String _dateKey(DateTime value) {
    final normalized = DateUtils.dateOnly(value);
    final month = normalized.month.toString().padLeft(2, '0');
    final day = normalized.day.toString().padLeft(2, '0');
    return '${normalized.year}-$month-$day';
  }
}
