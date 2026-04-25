import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/cupertino.dart';

import 'package:intake_food_journal/main.dart';

void main() {
  testWidgets('Journal screen is shown after splash', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'profile_setup_done': true});

    await tester.pumpWidget(const IntakeApp());
    await tester.pumpAndSettle(const Duration(milliseconds: 2200));

    expect(find.text('Today'), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
    expect(find.byIcon(CupertinoIcons.flame_fill), findsOneWidget);
  });
}
