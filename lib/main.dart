import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intake_food_journal/app.dart';

export 'package:intake_food_journal/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Keep app usable in local environments where Firebase is not configured.
  }

  runApp(const IntakeApp());
}
