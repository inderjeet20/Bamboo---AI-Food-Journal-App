import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intake_food_journal/app_config.dart';
import 'package:intake_food_journal/app_theme.dart';
import 'package:intake_food_journal/controllers/journal_controller.dart';
import 'package:intake_food_journal/services/auth_service.dart';
import 'package:intake_food_journal/services/firestore_sync_service.dart';
import 'package:intake_food_journal/services/local_storage_service.dart';
import 'package:intake_food_journal/services/openrouter_analyzer_service.dart';
import 'package:intake_food_journal/views/intake_home_page.dart';

class IntakeApp extends StatefulWidget {
  const IntakeApp({super.key});

  @override
  State<IntakeApp> createState() => _IntakeAppState();
}

class _IntakeAppState extends State<IntakeApp> {
  late final JournalController _controller;
  AuthService? _authService;
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();

    FirestoreSyncService? cloudSync;
    try {
      if (Firebase.apps.isNotEmpty) {
        cloudSync = FirestoreSyncService();
      }
    } catch (_) {
      cloudSync = null;
    }

    _controller = JournalController(
      storage: LocalStorageService(),
      analyzer: OpenRouterAnalyzerService(
        apiKey: AppConfig.openRouterApiKey,
        models: AppConfig.openRouterModels,
      ),
      cloudSync: cloudSync,
    );

    try {
      final auth = AuthService();
      _authService = auth;
      _authSubscription = auth.authStateChanges().listen((user) {
        if (user == null) {
          _controller.detachCloudUser();
        } else {
          unawaited(_controller.attachCloudUser(user.uid));
        }
        if (!mounted) {
          return;
        }
        setState(() {});
      });
    } catch (_) {
      _authService = null;
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: AppConfig.appName,
          theme: buildAppTheme(),
          darkTheme: buildDarkAppTheme(),
          themeMode: _controller.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: IntakeHomePage(
            controller: _controller,
            authService: _authService,
          ),
        );
      },
    );
  }
}
