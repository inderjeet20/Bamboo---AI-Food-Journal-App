import 'dart:convert';

import 'package:intake_food_journal/models/food_entry.dart';
import 'package:intake_food_journal/models/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static const String _entriesKey = 'food_entries_json';
  static const String _proModeKey = 'pro_mode_enabled';
  static const String _darkModeKey = 'dark_mode_enabled';
  static const String _profileKey = 'user_profile_json';
  static const String _profileDoneKey = 'profile_setup_done';
  static const String _swipeActionsKey = 'swipe_actions_enabled';

  Future<List<FoodEntry>> loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_entriesKey);
    if (raw == null || raw.isEmpty) {
      return <FoodEntry>[];
    }

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(FoodEntry.fromJson)
          .toList();
    } catch (_) {
      return <FoodEntry>[];
    }
  }

  Future<void> saveEntries(List<FoodEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(entries.map((entry) => entry.toJson()).toList());
    await prefs.setString(_entriesKey, payload);
  }

  Future<bool> loadProMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_proModeKey) ?? false;
  }

  Future<void> saveProMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_proModeKey, enabled);
  }

  Future<bool> loadDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_darkModeKey) ?? false;
  }

  Future<void> saveDarkMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, enabled);
  }

  Future<UserProfile> loadUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) {
      return UserProfile.defaults;
    }

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromJson(map);
    } catch (_) {
      return UserProfile.defaults;
    }
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  Future<bool> loadProfileSetupDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_profileDoneKey) ?? false;
  }

  Future<void> saveProfileSetupDone(bool done) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_profileDoneKey, done);
  }

  Future<bool> loadSwipeActionsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_swipeActionsKey) ?? true;
  }

  Future<void> saveSwipeActionsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_swipeActionsKey, enabled);
  }
}
