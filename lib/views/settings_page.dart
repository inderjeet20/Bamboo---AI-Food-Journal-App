import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intake_food_journal/app_theme.dart';
import 'package:intake_food_journal/controllers/journal_controller.dart';
import 'package:intake_food_journal/models/user_profile.dart';
import 'package:intake_food_journal/services/auth_service.dart';
import 'package:intake_food_journal/views/saved_meals_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    required this.controller,
    required this.authService,
    super.key,
  });

  final JournalController controller;
  final AuthService? authService;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final auth = authService;
        final user = auth?.currentUser;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppPalette.bgTopFor(context),
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            elevation: 0,
            centerTitle: true,
            title: Text(
              'Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppPalette.inkFor(context),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppPalette.bgTopFor(context),
                  AppPalette.bgBottomFor(context),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 26),
                children: [
                  _SectionCard(
                    title: 'Account',
                    icon: CupertinoIcons.person_crop_circle,
                    actionText: auth == null
                        ? null
                        : (user == null ? 'Sign In' : 'Sign Out'),
                    onActionTap: () async {
                      if (auth == null) {
                        return;
                      }
                      try {
                        if (user == null) {
                          await auth.signInWithGoogle();
                        } else {
                          await auth.signOut();
                        }
                        if (!context.mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                user == null
                                    ? 'Signed in successfully.'
                                    : 'Signed out successfully.',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                      } catch (error) {
                        if (!context.mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text('Authentication failed: $error'),
                              duration: const Duration(seconds: 3),
                            ),
                          );
                      }
                    },
                    child: Text(
                      auth == null
                          ? 'Authentication unavailable. Verify Firebase setup for this platform.'
                          : user == null
                          ? 'Not signed in. Use Google Sign-In to sync data across devices.'
                          : 'Signed in as ${user.email ?? user.uid}. Your data sync is active.',
                      style: secondaryTextStyle(
                        context,
                        size: 13,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Goal Profile',
                    icon: CupertinoIcons.person_crop_circle_fill,
                    actionText: 'Update',
                    onActionTap: () => _showProfileEditor(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ProfileSummary(profile: controller.profile),
                        const SizedBox(height: 10),
                        Text(
                          'Profile data powers your goals and daily macro targets.',
                          style: secondaryTextStyle(
                            context,
                            size: 12,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Better Results Tip',
                    icon: CupertinoIcons.info_circle_fill,
                    child: Text(
                      'Bamboo works better when you describe both food quantity and quality in detail (for example: 2 whole eggs, 1 cup cooked rice, grilled).',
                      style: secondaryTextStyle(
                        context,
                        size: 13,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Swipe Gestures',
                    icon: CupertinoIcons.hand_draw_fill,
                    child: Text(
                      'Right swipe favorites. Left swipe deletes (with confirmation).',
                      style: secondaryTextStyle(
                        context,
                        size: 13,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Appearance',
                    icon: CupertinoIcons.moon_stars_fill,
                    trailing: CupertinoSwitch(
                      value: controller.isDarkMode,
                      onChanged: controller.setDarkMode,
                    ),
                    child: Text(
                      'AMOLED mode uses true black backgrounds for better battery and contrast.',
                      style: secondaryTextStyle(
                        context,
                        size: 13,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Plan',
                    icon: CupertinoIcons.sparkles,
                    actionText: 'Open',
                    onActionTap: () => _openPlanPage(context),
                    trailing: _PlanBadge(isPro: controller.isProEnabled),
                    child: Text(
                      'See free vs pro features and pricing details.',
                      style: secondaryTextStyle(
                        context,
                        size: 13,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Saved Meals',
                    icon: CupertinoIcons.star_circle_fill,
                    actionText: 'Open',
                    onActionTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              SavedMealsPage(controller: controller),
                        ),
                      );
                    },
                    child: Text(
                      'Review, quickly add, and manage your favorite foods.',
                      style: secondaryTextStyle(
                        context,
                        size: 13,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openPlanPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _PlanPage(controller: controller),
      ),
    );
  }

  Future<void> _showProfileEditor(BuildContext context) async {
    final current = controller.profile;
    final ageController = TextEditingController(text: current.age.toString());
    final heightController = TextEditingController(
      text: current.heightCm.toStringAsFixed(0),
    );
    final weightController = TextEditingController(
      text: current.weightKg.toStringAsFixed(0),
    );
    final goalWeightController = TextEditingController(
      text: current.goalWeightKg.toStringAsFixed(1),
    );
    final calorieController = TextEditingController(
      text: current.goalCalories.toString(),
    );
    final proteinController = TextEditingController(
      text: current.goalProtein.toStringAsFixed(0),
    );
    final carbsController = TextEditingController(
      text: current.goalCarbs.toStringAsFixed(0),
    );
    final fatController = TextEditingController(
      text: current.goalFat.toStringAsFixed(0),
    );

    const allowed = <String>{'Female', 'Male', 'Other'};
    String gender = allowed.contains(current.gender) ? current.gender : 'Other';
    bool isAiCalculating = false;

    String goalModeText() {
      final currentWeight =
          double.tryParse(weightController.text.trim()) ?? current.weightKg;
      final goalWeight =
          double.tryParse(goalWeightController.text.trim()) ??
          current.goalWeightKg;
      final mode = _goalTypeFromWeights(currentWeight, goalWeight);
      if (mode == 'Maintain') {
        return 'Maintain';
      }
      return '$mode (${_formatKg((goalWeight - currentWeight).abs())} kg)';
    }

    Future<void> calculateTargetsWithAi(StateSetter setModalState) async {
      if (isAiCalculating) {
        return;
      }

      final age = int.tryParse(ageController.text.trim()) ?? current.age;
      final height =
          double.tryParse(heightController.text.trim()) ?? current.heightCm;
      final weight =
          double.tryParse(weightController.text.trim()) ?? current.weightKg;
      final goalWeight =
          double.tryParse(goalWeightController.text.trim()) ??
          current.goalWeightKg;

      setModalState(() {
        isAiCalculating = true;
      });

      try {
        final targets = await controller.suggestTargets(
          age: age,
          heightCm: height,
          weightKg: weight,
          goalWeightKg: goalWeight,
          gender: gender,
        );

        calorieController.text = targets.calories.toString();
        proteinController.text = targets.protein.toStringAsFixed(0);
        carbsController.text = targets.carbs.toStringAsFixed(0);
        fatController.text = targets.fat.toStringAsFixed(0);

        if (!context.mounted) {
          return;
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(targets.reasoning),
              duration: const Duration(seconds: 2),
            ),
          );
      } finally {
        setModalState(() {
          isAiCalculating = false;
        });
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              0,
              12,
              MediaQuery.viewInsetsOf(context).bottom + 12,
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: AppPalette.surfaceFor(context).withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: AppPalette.borderFor(context).withValues(alpha: 0.78),
                ),
              ),
              child: StatefulBuilder(
                builder: (context, setModalState) {
                  return SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color: AppPalette.borderFor(context),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Update Profile',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: AppPalette.inkFor(context),
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(
                                CupertinoIcons.xmark_circle_fill,
                              ),
                              color: AppPalette.mutedFor(context),
                            ),
                          ],
                        ),
                        Text(
                          'Edit your body details and target macros in one place.',
                          style: secondaryTextStyle(
                            context,
                            size: 12,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _EditorSection(
                          title: 'Body',
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _EditorField(
                                      label: 'Age',
                                      controller: ageController,
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _EditorField(
                                      label: 'Height (cm)',
                                      controller: heightController,
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _EditorField(
                                      label: 'Weight (kg)',
                                      controller: weightController,
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Gender',
                                  style: secondaryTextStyle(
                                    context,
                                    size: 12,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              CupertinoSlidingSegmentedControl<String>(
                                groupValue: gender,
                                children: const {
                                  'Female': Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: Text('Female'),
                                  ),
                                  'Male': Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: Text('Male'),
                                  ),
                                  'Other': Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: Text('Other'),
                                  ),
                                },
                                onValueChanged: (value) {
                                  if (value == null) {
                                    return;
                                  }
                                  setModalState(() {
                                    gender = value;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _EditorSection(
                          title: 'Goal',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _EditorField(
                                label: 'Goal Weight (kg)',
                                controller: goalWeightController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) {
                                  setModalState(() {});
                                },
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Mode: ${goalModeText()}',
                                style: secondaryTextStyle(
                                  context,
                                  size: 12,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              TextButton.icon(
                                onPressed: isAiCalculating
                                    ? null
                                    : () {
                                        unawaited(
                                          calculateTargetsWithAi(setModalState),
                                        );
                                      },
                                icon: isAiCalculating
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        CupertinoIcons.sparkles,
                                        size: 16,
                                      ),
                                label: Text(
                                  isAiCalculating
                                      ? 'Calculating...'
                                      : 'Auto-calculate targets with AI',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _EditorSection(
                          title: 'Daily Targets',
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  10,
                                  12,
                                  10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppPalette.surfaceFor(
                                    context,
                                  ).withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppPalette.borderFor(context),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Calories',
                                        style: secondaryTextStyle(
                                          context,
                                          size: 12,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 98,
                                      child: TextField(
                                        controller: calorieController,
                                        keyboardType: TextInputType.number,
                                        textAlign: TextAlign.right,
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          hintText: 'kcal',
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: AppPalette.inkFor(context),
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _EditorField(
                                      label: 'Protein (g)',
                                      controller: proteinController,
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _EditorField(
                                      label: 'Carbs (g)',
                                      controller: carbsController,
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _EditorField(
                                      label: 'Fat (g)',
                                      controller: fatController,
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () async {
                              final weightKg =
                                  double.tryParse(
                                    weightController.text.trim(),
                                  ) ??
                                  current.weightKg;
                              final goalWeightKg =
                                  double.tryParse(
                                    goalWeightController.text.trim(),
                                  ) ??
                                  current.goalWeightKg;
                              final goalType = _goalTypeFromWeights(
                                weightKg,
                                goalWeightKg,
                              );

                              final updated = UserProfile(
                                age:
                                    int.tryParse(ageController.text.trim()) ??
                                    current.age,
                                heightCm:
                                    double.tryParse(
                                      heightController.text.trim(),
                                    ) ??
                                    current.heightCm,
                                weightKg: weightKg,
                                goalWeightKg: goalWeightKg,
                                gender: gender,
                                goalCalories:
                                    int.tryParse(
                                      calorieController.text.trim(),
                                    ) ??
                                    current.goalCalories,
                                goalProtein:
                                    double.tryParse(
                                      proteinController.text.trim(),
                                    ) ??
                                    current.goalProtein,
                                goalCarbs:
                                    double.tryParse(
                                      carbsController.text.trim(),
                                    ) ??
                                    current.goalCarbs,
                                goalFat:
                                    double.tryParse(
                                      fatController.text.trim(),
                                    ) ??
                                    current.goalFat,
                                goalType: goalType,
                              );

                              await controller.saveProfile(updated);
                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                            child: const Text('Save Profile'),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );

    ageController.dispose();
    heightController.dispose();
    weightController.dispose();
    goalWeightController.dispose();
    calorieController.dispose();
    proteinController.dispose();
    carbsController.dispose();
    fatController.dispose();
  }
}

class _PlanPage extends StatelessWidget {
  const _PlanPage({required this.controller});

  final JournalController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppPalette.bgTopFor(context),
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            title: const Text('Plan'),
            centerTitle: true,
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppPalette.bgTopFor(context),
                  AppPalette.bgBottomFor(context),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _SectionCard(
                  title: 'Current Plan',
                  icon: CupertinoIcons.check_mark_circled_solid,
                  trailing: _PlanBadge(isPro: controller.isProEnabled),
                  child: Text(
                    controller.isProEnabled
                        ? 'You are on Pro right now.'
                        : 'You are on Free right now.',
                    style: secondaryTextStyle(
                      context,
                      size: 12,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: 'Free Includes',
                  icon: CupertinoIcons.circle_grid_3x3_fill,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      _PlanLine(text: 'Meal logging and daily totals'),
                      _PlanLine(text: 'AI nutrition estimate for each meal'),
                      _PlanLine(text: 'Saved meals and day history'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: 'Pro Extras',
                  icon: CupertinoIcons.sparkles,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _PlanLine(
                        text: 'Deeper analytics and goal insights',
                      ),
                      const _PlanLine(
                        text: 'Priority AI processing and richer breakdown',
                      ),
                      const _PlanLine(
                        text: 'Upcoming personalized coaching features',
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppPalette.surfaceFor(
                            context,
                          ).withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pricing',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: AppPalette.inkFor(context),
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Pro Monthly: Rs 49 / month',
                              style: secondaryTextStyle(
                                context,
                                size: 12,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Pro Yearly: Rs 499 / year',
                              style: secondaryTextStyle(
                                context,
                                size: 12,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () async {
                                      await controller.setProMode(true);
                                      if (!context.mounted) {
                                        return;
                                      }
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Pro monthly plan selected.',
                                            ),
                                            duration: Duration(seconds: 1),
                                          ),
                                        );
                                    },
                                    child: const Text('Choose Monthly'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () async {
                                      await controller.setProMode(true);
                                      if (!context.mounted) {
                                        return;
                                      }
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Pro yearly plan selected.',
                                            ),
                                            duration: Duration(seconds: 1),
                                          ),
                                        );
                                    },
                                    child: const Text('Choose Yearly'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
    this.actionText,
    this.onActionTap,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;
  final String? actionText;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final controls = <Widget?>[
      actionText == null
          ? null
          : TextButton(onPressed: onActionTap, child: Text(actionText!)),
      trailing,
    ].whereType<Widget>().toList(growable: false);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: AppPalette.surfaceFor(context).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.borderFor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppPalette.inkFor(context), size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppPalette.inkFor(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              ...controls,
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _EditorSection extends StatelessWidget {
  const _EditorSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppPalette.bgTopFor(context).withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppPalette.inkFor(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _EditorField extends StatelessWidget {
  const _EditorField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: AppPalette.surfaceFor(context).withValues(alpha: 0.9),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: AppPalette.inkFor(context)),
    );
  }
}

String _goalTypeFromWeights(double currentWeight, double goalWeight) {
  const epsilon = 0.2;
  if ((goalWeight - currentWeight).abs() <= epsilon) {
    return 'Maintain';
  }
  return goalWeight < currentWeight ? 'Lose' : 'Gain';
}

String _formatKg(double value) {
  return value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1);
}

class _PlanBadge extends StatelessWidget {
  const _PlanBadge({required this.isPro});

  final bool isPro;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isPro
            ? AppPalette.accent.withValues(alpha: 0.14)
            : AppPalette.surfaceFor(context).withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isPro
              ? AppPalette.accent.withValues(alpha: 0.4)
              : AppPalette.borderFor(context),
        ),
      ),
      child: Text(
        isPro ? 'Current: Pro' : 'Current: Free',
        style: secondaryTextStyle(
          context,
          size: 12,
          color: isPro ? AppPalette.accent : AppPalette.inkFor(context),
          weight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PlanLine extends StatelessWidget {
  const _PlanLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '-',
            style: secondaryTextStyle(
              context,
              size: 13,
              weight: FontWeight.w700,
              color: AppPalette.inkFor(context),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: secondaryTextStyle(
                context,
                size: 13,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSummary extends StatelessWidget {
  const _ProfileSummary({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final mode = _goalTypeFromWeights(profile.weightKg, profile.goalWeightKg);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _StatChip(label: '${profile.goalCalories} kcal goal'),
        _StatChip(label: 'Goal wt ${_formatKg(profile.goalWeightKg)} kg'),
        _StatChip(label: 'Mode $mode'),
        _StatChip(label: 'P ${profile.goalProtein.toStringAsFixed(0)}g'),
        _StatChip(label: 'C ${profile.goalCarbs.toStringAsFixed(0)}g'),
        _StatChip(label: 'F ${profile.goalFat.toStringAsFixed(0)}g'),
        _StatChip(label: '${profile.heightCm.toStringAsFixed(0)} cm'),
        _StatChip(label: '${profile.weightKg.toStringAsFixed(0)} kg'),
        _StatChip(label: '${profile.age} years'),
        _StatChip(label: profile.gender),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppPalette.surfaceFor(context).withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppPalette.borderFor(context)),
      ),
      child: Text(
        label,
        style: secondaryTextStyle(
          context,
          size: 12,
          weight: FontWeight.w700,
          color: AppPalette.inkFor(context),
        ),
      ),
    );
  }
}
