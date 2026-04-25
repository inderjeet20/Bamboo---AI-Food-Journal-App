import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intake_food_journal/app_config.dart';
import 'package:intake_food_journal/app_theme.dart';
import 'package:intake_food_journal/controllers/journal_controller.dart';
import 'package:intake_food_journal/models/food_entry.dart';
import 'package:intake_food_journal/models/nutrition_models.dart';
import 'package:intake_food_journal/models/user_profile.dart';
import 'package:intake_food_journal/services/auth_service.dart';
import 'package:intake_food_journal/views/settings_page.dart';
import 'package:intl/intl.dart';

class IntakeHomePage extends StatefulWidget {
  const IntakeHomePage({
    required this.controller,
    required this.authService,
    super.key,
  });

  final JournalController controller;
  final AuthService? authService;

  @override
  State<IntakeHomePage> createState() => _IntakeHomePageState();
}

class _IntakeHomePageState extends State<IntakeHomePage> {
  bool _showSplash = true;
  bool _showWelcome = false;
  bool _showProfileSetup = false;
  bool _isSigningInGoogle = false;
  final Map<String, FocusNode> _focusNodes = <String, FocusNode>{};

  JournalController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    await Future.wait<void>([
      _controller.initialize(),
      Future<void>.delayed(const Duration(milliseconds: 900)),
    ]);

    if (!mounted) {
      return;
    }

    setState(() {
      _showSplash = false;
      _showWelcome = _controller.needsProfileSetup;
      _showProfileSetup = false;
    });
  }

  void _startProfileSetup() {
    setState(() {
      _showWelcome = false;
      _showProfileSetup = true;
    });
  }

  Future<void> _handleContinueWithGoogle() async {
    if (_isSigningInGoogle) {
      return;
    }

    setState(() {
      _isSigningInGoogle = true;
    });

    try {
      final authService = widget.authService;
      if (authService == null) {
        throw Exception('Firebase Auth is not configured for this platform.');
      }
      await authService.signInWithGoogle();
      if (!mounted) {
        return;
      }
      _startProfileSetup();
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Google Sign-In failed: $error'),
            duration: const Duration(seconds: 3),
          ),
        );
    } finally {
      if (mounted) {
        setState(() {
          _isSigningInGoogle = false;
        });
      }
    }
  }

  Future<void> _completeProfileSetup(UserProfile profile) async {
    await _controller.saveProfile(profile);
    if (!mounted) {
      return;
    }

    setState(() {
      _showWelcome = false;
      _showProfileSetup = false;
    });
  }

  @override
  void dispose() {
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  FocusNode _focusNodeForEntry(FoodEntry entry) {
    return _focusNodes.putIfAbsent(entry.id, FocusNode.new);
  }

  void _pruneFocusNodes(List<FoodEntry> entries) {
    final validIds = entries.map((entry) => entry.id).toSet();
    final staleIds = _focusNodes.keys
        .where((id) => !validIds.contains(id))
        .toList(growable: false);

    for (final id in staleIds) {
      final node = _focusNodes.remove(id);
      if (node == null) {
        continue;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        node.dispose();
      });
    }
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash || !_controller.ready) {
      return const _SplashView();
    }

    if (_showWelcome) {
      return _WelcomeView(
        onContinue: _handleContinueWithGoogle,
        isBusy: _isSigningInGoogle,
      );
    }

    if (_showProfileSetup) {
      return _ProfileSetupView(
        controller: _controller,
        initialProfile: _controller.profile,
        onBack: () {
          setState(() {
            _showWelcome = true;
            _showProfileSetup = false;
          });
        },
        onSubmit: _completeProfileSetup,
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final entries = _controller.entriesForSelectedDate();
        final totals = _controller.totalsForSelectedDate();
        final analyzedEntries = _controller.analyzedEntriesForSelectedDate();
        final bottomSafeInset = MediaQuery.paddingOf(context).bottom;

        _pruneFocusNodes(entries);

        return Scaffold(
          resizeToAvoidBottomInset: false,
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
            child: Stack(
              children: [
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                        child: _TopBar(
                          selectedDate: _controller.selectedDate,
                          streakCount: _controller.streakCount,
                          onDateTap: _openCalendar,
                          onStreakTap: _openStreakHeatmap,
                          onSettingsTap: _openSettings,
                        ),
                      ),
                      Expanded(
                        child: RepaintBoundary(
                          child: ListView.separated(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.manual,
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: EdgeInsets.fromLTRB(
                              16,
                              10,
                              16,
                              110 + bottomSafeInset,
                            ),
                            itemCount: entries.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final entry = entries[index];

                              Widget row = _JournalRow(
                                entry: entry,
                                controller: _controller.controllerForEntry(
                                  entry,
                                ),
                                focusNode: _focusNodeForEntry(entry),
                                onTextChanged: (value) =>
                                    _controller.onEntryChanged(entry, value),
                                onSubmit: () async {
                                  await _controller.submitEntry(entry.id);
                                },
                                onRetry: () =>
                                    _controller.retryAnalysis(entry.id),
                                onStatusTap: entry.analysis != null
                                    ? () => _openEntryDetails(entry)
                                    : null,
                              );

                              final dismissDirection = entry.hasText
                                  ? DismissDirection.horizontal
                                  : DismissDirection.none;
                              row = Dismissible(
                                key: ValueKey<String>('swipe_${entry.id}'),
                                direction: dismissDirection,
                                resizeDuration: const Duration(
                                  milliseconds: 170,
                                ),
                                background: _SwipeBackground(
                                  direction: DismissDirection.startToEnd,
                                  isSaved: entry.isSavedMeal,
                                ),
                                secondaryBackground: const _SwipeBackground(
                                  direction: DismissDirection.endToStart,
                                ),
                                confirmDismiss: (direction) async {
                                  if (!entry.hasText) {
                                    return false;
                                  }

                                  if (direction ==
                                      DismissDirection.endToStart) {
                                    final shouldDelete = await showDialog<bool>(
                                      context: context,
                                      builder: (context) {
                                        return AlertDialog(
                                          title: const Text('Delete entry?'),
                                          content: Text(
                                            'Delete "${entry.text}" from this day?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () {
                                                Navigator.of(
                                                  context,
                                                ).pop(false);
                                              },
                                              child: const Text('Cancel'),
                                            ),
                                            FilledButton(
                                              onPressed: () {
                                                Navigator.of(context).pop(true);
                                              },
                                              child: const Text('Delete'),
                                            ),
                                          ],
                                        );
                                      },
                                    );

                                    return shouldDelete == true;
                                  }

                                  if (direction ==
                                      DismissDirection.startToEnd) {
                                    final messenger = ScaffoldMessenger.of(
                                      context,
                                    );
                                    await _controller.toggleSaved(entry.id);
                                    if (!mounted) {
                                      return false;
                                    }
                                    final message = entry.isSavedMeal
                                        ? 'Removed from favorites'
                                        : 'Added to favorites';
                                    messenger
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(message),
                                          duration: const Duration(
                                            milliseconds: 950,
                                          ),
                                        ),
                                      );
                                    return false;
                                  }

                                  return false;
                                },
                                onDismissed: (direction) {
                                  if (direction !=
                                      DismissDirection.endToStart) {
                                    return;
                                  }

                                  final deletedEntry = entry;
                                  unawaited(() async {
                                    await _controller.deleteEntry(entry.id);
                                    if (!mounted) {
                                      return;
                                    }
                                    final messenger = ScaffoldMessenger.of(
                                      this.context,
                                    );
                                    messenger
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: const Text('Entry deleted'),
                                          duration: const Duration(seconds: 4),
                                          action: SnackBarAction(
                                            label: 'Undo',
                                            onPressed: () {
                                              unawaited(
                                                _controller.restoreEntry(
                                                  deletedEntry,
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      );
                                  }());
                                },
                                child: row,
                              );

                              return row;
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: bottomSafeInset + 12,
                  child: GestureDetector(
                    onTap: analyzedEntries.isEmpty ? null : _openOverallDetails,
                    child: _BottomTotalsBar(
                      totals: totals,
                      profile: _controller.profile,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openCalendar() async {
    _dismissKeyboard();
    final now = DateUtils.dateOnly(DateTime.now());
    final initial = DateUtils.dateOnly(_controller.selectedDate);

    final selected = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(2020, 1, 1),
      lastDate: now,
      helpText: 'Select date',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: AppPalette.accent),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (selected != null) {
      await _controller.setSelectedDate(selected);
    }
  }

  void _openStreakHeatmap() {
    _dismissKeyboard();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StreakHeatmapSheet(
        streakCount: _controller.streakCount,
        loggedDates: _controller.loggedDates,
      ),
    );
  }

  void _openSettings() {
    _dismissKeyboard();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(
          controller: _controller,
          authService: widget.authService,
        ),
      ),
    );
  }

  void _openOverallDetails() {
    _dismissKeyboard();
    final analyzed = _controller.analyzedEntriesForSelectedDate();
    if (analyzed.isEmpty) {
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OverallNutritionSheet(
        date: _controller.selectedDate,
        profile: _controller.profile,
        entries: analyzed,
        onEntryTap: _openEntryDetails,
      ),
    );
  }

  void _openEntryDetails(FoodEntry entry) {
    _dismissKeyboard();
    if (entry.analysis == null) {
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EntryNutritionSheet(entry: entry),
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppPalette.borderFor(context),
                    width: 1.4,
                  ),
                  color: AppPalette.surfaceFor(context).withValues(alpha: 0.78),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    AppConfig.appIconAsset,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                AppConfig.appName,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AppPalette.inkFor(context),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Track smarter. Eat calmer.',
                style: secondaryTextStyle(
                  context,
                  size: 14,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeView extends StatelessWidget {
  const _WelcomeView({required this.onContinue, required this.isBusy});

  final Future<void> Function() onContinue;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppPalette.bgTopFor(context),
              AppPalette.bgBottomFor(context),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    AppConfig.appIconAsset,
                    width: 86,
                    height: 86,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Welcome to Bamboo',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppPalette.inkFor(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'A clean food journal with AI nutrition help and mindful tracking.',
                  style: secondaryTextStyle(
                    context,
                    size: 15,
                    color: AppPalette.mutedFor(context),
                    weight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.inkFor(context),
                      foregroundColor: AppPalette.surfaceFor(context),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: isBusy ? null : () => unawaited(onContinue()),
                    icon: const Icon(CupertinoIcons.globe, size: 20),
                    label: Text(
                      isBusy ? 'Connecting...' : 'Continue with Google',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppPalette.surfaceFor(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    'By continuing, you agree to Bamboo terms and privacy policy.',
                    textAlign: TextAlign.center,
                    style: secondaryTextStyle(
                      context,
                      size: 12,
                      color: AppPalette.mutedFor(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileSetupView extends StatefulWidget {
  const _ProfileSetupView({
    required this.controller,
    required this.initialProfile,
    required this.onBack,
    required this.onSubmit,
  });

  final JournalController controller;
  final UserProfile initialProfile;
  final VoidCallback onBack;
  final ValueChanged<UserProfile> onSubmit;

  @override
  State<_ProfileSetupView> createState() => _ProfileSetupViewState();
}

class _ProfileSetupViewState extends State<_ProfileSetupView> {
  late final PageController _pageController;
  late final TextEditingController _ageController;
  late final TextEditingController _heightController;
  late final TextEditingController _weightController;
  late final TextEditingController _goalWeightController;
  late final TextEditingController _calorieController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;
  late final UserProfile _baseProfile;
  late String _gender;
  int _stepIndex = 0;
  bool _isAiCalculating = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _baseProfile = p;
    _pageController = PageController();
    _ageController = TextEditingController(text: p.age.toString());
    _heightController = TextEditingController(
      text: p.heightCm.toStringAsFixed(0),
    );
    _weightController = TextEditingController(
      text: p.weightKg.toStringAsFixed(0),
    );
    _goalWeightController = TextEditingController(
      text: p.goalWeightKg.toStringAsFixed(1),
    );
    _calorieController = TextEditingController(text: p.goalCalories.toString());
    _proteinController = TextEditingController(
      text: p.goalProtein.toStringAsFixed(0),
    );
    _carbsController = TextEditingController(
      text: p.goalCarbs.toStringAsFixed(0),
    );
    _fatController = TextEditingController(text: p.goalFat.toStringAsFixed(0));
    const allowed = <String>{'Female', 'Male', 'Other'};
    _gender = allowed.contains(p.gender) ? p.gender : 'Other';
  }

  @override
  void dispose() {
    _pageController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _goalWeightController.dispose();
    _calorieController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final p = _baseProfile;
    final weightKg =
        double.tryParse(_weightController.text.trim()) ?? p.weightKg;
    final goalWeightKg =
        double.tryParse(_goalWeightController.text.trim()) ?? p.goalWeightKg;
    final goalType = _goalTypeFromWeights(weightKg, goalWeightKg);

    final next = UserProfile(
      age: int.tryParse(_ageController.text.trim()) ?? p.age,
      heightCm: double.tryParse(_heightController.text.trim()) ?? p.heightCm,
      weightKg: weightKg,
      goalWeightKg: goalWeightKg,
      gender: _gender,
      goalCalories:
          int.tryParse(_calorieController.text.trim()) ?? p.goalCalories,
      goalProtein:
          double.tryParse(_proteinController.text.trim()) ?? p.goalProtein,
      goalCarbs: double.tryParse(_carbsController.text.trim()) ?? p.goalCarbs,
      goalFat: double.tryParse(_fatController.text.trim()) ?? p.goalFat,
      goalType: goalType,
    );
    widget.onSubmit(next);
  }

  void _goNext() {
    if (_stepIndex >= 2) {
      unawaited(_save());
      return;
    }
    final next = _stepIndex + 1;
    setState(() {
      _stepIndex = next;
    });
    _pageController.animateToPage(
      next,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  Future<void> _calculateTargetsWithAi() async {
    if (_isAiCalculating) {
      return;
    }

    final age = int.tryParse(_ageController.text.trim()) ?? _baseProfile.age;
    final height =
        double.tryParse(_heightController.text.trim()) ?? _baseProfile.heightCm;
    final weight =
        double.tryParse(_weightController.text.trim()) ?? _baseProfile.weightKg;
    final goalWeight =
        double.tryParse(_goalWeightController.text.trim()) ??
        _baseProfile.goalWeightKg;

    setState(() {
      _isAiCalculating = true;
    });

    try {
      final targets = await widget.controller.suggestTargets(
        age: age,
        heightCm: height,
        weightKg: weight,
        goalWeightKg: goalWeight,
        gender: _gender,
      );

      if (!mounted) {
        return;
      }

      _calorieController.text = targets.calories.toString();
      _proteinController.text = targets.protein.toStringAsFixed(0);
      _carbsController.text = targets.carbs.toStringAsFixed(0);
      _fatController.text = targets.fat.toStringAsFixed(0);

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(targets.reasoning),
            duration: const Duration(seconds: 2),
          ),
        );
    } finally {
      if (mounted) {
        setState(() {
          _isAiCalculating = false;
        });
      }
    }
  }

  void _goBack() {
    if (_stepIndex == 0) {
      widget.onBack();
      return;
    }
    final previous = _stepIndex - 1;
    setState(() {
      _stepIndex = previous;
    });
    _pageController.animateToPage(
      previous,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _stepIndex == 2;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppPalette.bgTopFor(context),
              AppPalette.bgBottomFor(context),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 18, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _goBack,
                      icon: const Icon(CupertinoIcons.back),
                    ),
                    const Spacer(),
                    _StepDots(currentStep: _stepIndex, steps: 3),
                    const Spacer(),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _OnboardingPanel(
                        title: 'How old are you?',
                        subtitle: 'This helps us tailor your goals.',
                        child: Column(
                          children: [
                            _OnboardingField(
                              label: 'Age',
                              controller: _ageController,
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Gender',
                                style: secondaryTextStyle(
                                  context,
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: AppPalette.inkFor(context),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            CupertinoSlidingSegmentedControl<String>(
                              groupValue: _gender,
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
                                setState(() {
                                  _gender = value;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      _OnboardingPanel(
                        title: 'Your body',
                        subtitle: 'Tell us your height and weight.',
                        child: Row(
                          children: [
                            Expanded(
                              child: _OnboardingField(
                                label: 'Height (cm)',
                                controller: _heightController,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _OnboardingField(
                                label: 'Weight (kg)',
                                controller: _weightController,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _OnboardingPanel(
                        title: "What's your goal?",
                        subtitle: 'Set your goal weight and targets.',
                        child: Column(
                          children: [
                            _OnboardingField(
                              label: 'Goal Weight (kg)',
                              controller: _goalWeightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _goalWeightController,
                              builder: (context, _, _) {
                                final currentWeight =
                                    double.tryParse(
                                      _weightController.text.trim(),
                                    ) ??
                                    _baseProfile.weightKg;
                                final goalWeight =
                                    double.tryParse(
                                      _goalWeightController.text.trim(),
                                    ) ??
                                    _baseProfile.goalWeightKg;
                                final mode = _goalTypeFromWeights(
                                  currentWeight,
                                  goalWeight,
                                );

                                return Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    mode == 'Maintain'
                                        ? 'Goal mode: Maintain'
                                        : 'Goal mode: $mode (${_formatKg((goalWeight - currentWeight).abs())} kg)',
                                    style: secondaryTextStyle(
                                      context,
                                      size: 12,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: _isAiCalculating
                                    ? null
                                    : _calculateTargetsWithAi,
                                icon: _isAiCalculating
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
                                  _isAiCalculating
                                      ? 'Calculating...'
                                      : 'Auto-calculate targets with AI',
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            _OnboardingField(
                              label: 'Daily Calories',
                              controller: _calorieController,
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _OnboardingField(
                                    label: 'Protein (g)',
                                    controller: _proteinController,
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _OnboardingField(
                                    label: 'Carbs (g)',
                                    controller: _carbsController,
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _OnboardingField(
                                    label: 'Fat (g)',
                                    controller: _fatController,
                                    keyboardType: TextInputType.number,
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
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _goNext,
                    child: Text(isLast ? 'Start Journaling' : 'Continue'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.currentStep, required this.steps});

  final int currentStep;
  final int steps;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(steps, (index) {
        final active = index <= currentStep;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 18 : 12,
          height: 4,
          decoration: BoxDecoration(
            color: active
                ? AppPalette.accent.withValues(alpha: 0.9)
                : AppPalette.borderFor(context),
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }
}

class _OnboardingPanel extends StatelessWidget {
  const _OnboardingPanel({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.surfaceFor(context).withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppPalette.borderFor(context).withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppPalette.inkFor(context),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: secondaryTextStyle(
              context,
              size: 13,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _OnboardingField extends StatelessWidget {
  const _OnboardingField({
    required this.label,
    required this.controller,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: AppPalette.surfaceFor(context).withValues(alpha: 0.92),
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

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.selectedDate,
    required this.streakCount,
    required this.onDateTap,
    required this.onStreakTap,
    required this.onSettingsTap,
  });

  final DateTime selectedDate;
  final int streakCount;
  final VoidCallback onDateTap;
  final VoidCallback onStreakTap;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    final dateText = DateUtils.isSameDay(selectedDate, DateTime.now())
        ? 'Today'
        : DateFormat('MMM d').format(selectedDate);

    return SizedBox(
      height: 46,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                AppConfig.appIconAsset,
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Center(
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: AppPalette.surfaceFor(
                  context,
                ).withValues(alpha: 0.78),
                foregroundColor: AppPalette.inkFor(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 10,
                ),
              ),
              onPressed: onDateTap,
              child: Text(
                dateText,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppPalette.inkFor(context),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: onStreakTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.surfaceFor(
                        context,
                      ).withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppPalette.borderFor(
                          context,
                        ).withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.flame_fill,
                          color: AppPalette.warning,
                          size: 16,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '$streakCount',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: AppPalette.inkFor(context),
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: onSettingsTap,
                  icon: Icon(
                    CupertinoIcons.gear_alt_fill,
                    color: AppPalette.inkFor(context),
                    size: 21,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({required this.direction, this.isSaved = false});

  final DismissDirection direction;
  final bool isSaved;

  @override
  Widget build(BuildContext context) {
    final isStartToEnd = direction == DismissDirection.startToEnd;
    final isDelete = direction == DismissDirection.endToStart;

    return Container(
      decoration: BoxDecoration(
        color: isDelete
            ? AppPalette.danger.withValues(alpha: 0.16)
            : AppPalette.warning.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDelete
              ? AppPalette.danger.withValues(alpha: 0.35)
              : AppPalette.warning.withValues(alpha: 0.35),
        ),
      ),
      alignment: isStartToEnd ? Alignment.centerLeft : Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: isStartToEnd
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        children: [
          if (isStartToEnd)
            _SwipeHintLabel(
              icon: isSaved
                  ? CupertinoIcons.star_slash
                  : CupertinoIcons.star_fill,
              text: isSaved ? 'Unfavorite' : 'Favorite',
            ),
          if (!isStartToEnd)
            const _SwipeHintLabel(icon: CupertinoIcons.delete, text: 'Delete'),
        ],
      ),
    );
  }
}

class _SwipeHintLabel extends StatelessWidget {
  const _SwipeHintLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppPalette.inkFor(context), size: 16),
        const SizedBox(width: 6),
        Text(
          text,
          style: secondaryTextStyle(
            context,
            size: 13,
            color: AppPalette.inkFor(context),
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _JournalRow extends StatelessWidget {
  const _JournalRow({
    required this.entry,
    required this.controller,
    required this.focusNode,
    required this.onTextChanged,
    required this.onSubmit,
    required this.onRetry,
    required this.onStatusTap,
  });

  final FoodEntry entry;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onTextChanged;
  final Future<void> Function() onSubmit;
  final VoidCallback onRetry;
  final VoidCallback? onStatusTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.transparent),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              focusNode: focusNode,
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.done,
              cursorColor: AppPalette.accent,
              keyboardAppearance: AppPalette.isDark(context)
                  ? Brightness.dark
                  : Brightness.light,
              decoration: InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
                hintText: entry.hasText ? null : 'Tap to enter food',
                hintStyle: secondaryTextStyle(
                  context,
                  size: 12,
                  color: AppPalette.mutedFor(context).withValues(alpha: 0.42),
                  weight: FontWeight.w500,
                ),
              ),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 15,
                color: AppPalette.inkFor(context),
                height: 1.34,
              ),
              onChanged: onTextChanged,
              onSubmitted: (_) {
                unawaited(onSubmit());
              },
            ),
          ),
          const SizedBox(width: 8),
          _StatusAction(entry: entry, onRetry: onRetry, onTap: onStatusTap),
        ],
      ),
    );
  }
}

class _StatusAction extends StatelessWidget {
  const _StatusAction({
    required this.entry,
    required this.onRetry,
    required this.onTap,
  });

  final FoodEntry entry;
  final VoidCallback onRetry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (entry.isAnalyzing) {
      return const _ThinkingPulseText();
    }

    if (entry.errorMessage != null) {
      return GestureDetector(
        onTap: onRetry,
        child: Text(
          'Retry',
          style: secondaryTextStyle(
            context,
            size: 13,
            color: AppPalette.danger,
            weight: FontWeight.w700,
          ),
        ),
      );
    }

    if (entry.analysis != null) {
      final analysis = entry.analysis!;
      return GestureDetector(
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (entry.isSavedMeal)
              Icon(
                CupertinoIcons.star_fill,
                size: 13,
                color: AppPalette.warning,
              ),
            if (entry.isSavedMeal) const SizedBox(width: 4),
            Text(
              '${analysis.calories.toStringAsFixed(0)} cal',
              style: secondaryTextStyle(
                context,
                size: 13,
                color: AppPalette.accent,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox(height: 18);
  }
}

class _ThinkingPulseText extends StatefulWidget {
  const _ThinkingPulseText();

  @override
  State<_ThinkingPulseText> createState() => _ThinkingPulseTextState();
}

class _ThinkingPulseTextState extends State<_ThinkingPulseText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        final color = Color.lerp(
          AppPalette.mutedFor(context),
          AppPalette.accent,
          t,
        );
        final glow = 2 + (7 * t);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: AppPalette.surfaceFor(context).withValues(alpha: 0.55),
            boxShadow: [
              BoxShadow(
                color: (color ?? AppPalette.accent).withValues(alpha: 0.28),
                blurRadius: glow,
                spreadRadius: 0.2,
              ),
            ],
          ),
          child: Text(
            'Thinking',
            style: secondaryTextStyle(
              context,
              size: 12,
              color: color,
              weight: FontWeight.w700,
            ),
          ),
        );
      },
    );
  }
}

class _BottomTotalsBar extends StatelessWidget {
  const _BottomTotalsBar({required this.totals, required this.profile});

  final NutritionSnapshot totals;
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final ratio = (totals.calories / profile.goalCalories)
        .clamp(0, 2)
        .toDouble();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppPalette.surfaceFor(context).withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppPalette.borderFor(context).withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '🔥 ${totals.calories.toStringAsFixed(0)} / ${profile.goalCalories} kcal',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppPalette.inkFor(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${(ratio * 100).toStringAsFixed(0)}%',
                style: secondaryTextStyle(
                  context,
                  size: 13,
                  color: AppPalette.accent,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 7,
              value: ratio.clamp(0, 1),
              backgroundColor: AppPalette.borderFor(
                context,
              ).withValues(alpha: 0.5),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppPalette.accent,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _MacroMini(
                  label: 'Protein',
                  value:
                      '${totals.protein.toStringAsFixed(0)} / ${profile.goalProtein.toStringAsFixed(0)}g',
                  color: AppPalette.protein,
                ),
              ),
              Expanded(
                child: _MacroMini(
                  label: 'Carbs',
                  value:
                      '${totals.carbs.toStringAsFixed(0)} / ${profile.goalCarbs.toStringAsFixed(0)}g',
                  color: AppPalette.carb,
                ),
              ),
              Expanded(
                child: _MacroMini(
                  label: 'Fat',
                  value:
                      '${totals.fat.toStringAsFixed(0)} / ${profile.goalFat.toStringAsFixed(0)}g',
                  color: AppPalette.fat,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverallNutritionSheet extends StatelessWidget {
  const _OverallNutritionSheet({
    required this.date,
    required this.profile,
    required this.entries,
    required this.onEntryTap,
  });

  final DateTime date;
  final UserProfile profile;
  final List<FoodEntry> entries;
  final ValueChanged<FoodEntry> onEntryTap;

  String _buildOverallThought(NutritionSnapshot total) {
    final ratio = profile.goalCalories <= 0
        ? 1.0
        : total.calories / profile.goalCalories;

    String alignment;
    if (profile.goalType == 'Lose') {
      alignment = ratio <= 1.0
          ? 'You stayed within your calorie target, which supports your fat-loss direction.'
          : 'You went above your calorie target, so fat-loss progress may slow unless later meals are lighter.';
    } else if (profile.goalType == 'Gain') {
      alignment = ratio >= 1.0
          ? 'You met or exceeded your calorie target, which supports your gain goal.'
          : 'You were below your calorie target, so consider adding a calorie-dense meal or snack.';
    } else {
      alignment = (ratio - 1).abs() <= 0.12
          ? 'Your calories are close to target, which is good for maintenance.'
          : 'Your calories are drifting from maintenance target, so small portion tweaks can rebalance the day.';
    }

    final proteinRatio = profile.goalProtein <= 0
        ? 1.0
        : total.protein / profile.goalProtein;
    final proteinLine = proteinRatio >= 0.9
        ? 'Protein coverage looks solid for recovery and satiety.'
        : 'Protein is a bit low versus target; add a protein-forward option in the next meal.';

    final summarySnippets = entries
        .map((entry) => entry.analysis?.summary.trim() ?? '')
        .where((text) => text.isNotEmpty)
        .take(2)
        .join(' ');

    if (summarySnippets.isEmpty) {
      return '$alignment $proteinLine';
    }

    return '$alignment $proteinLine $summarySnippets';
  }

  @override
  Widget build(BuildContext context) {
    final total = NutritionSnapshot.sum(
      entries.map((entry) => entry.analysis!).toList(),
    );
    final overallThought = _buildOverallThought(total);
    final calorieProgress = profile.goalCalories <= 0
        ? 0.0
        : (total.calories / profile.goalCalories).clamp(0, 1).toDouble();

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.48,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppPalette.surfaceFor(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            children: [
              Center(
                child: Container(
                  width: 46,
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
                      'Nutrition Details',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: AppPalette.inkFor(context),
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(CupertinoIcons.xmark_circle_fill),
                    color: AppPalette.mutedFor(context),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppPalette.bgTopFor(context).withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  DateFormat('EEE, MMM d').format(date),
                  style: secondaryTextStyle(
                    context,
                    size: 12,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppPalette.bgTopFor(context).withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppPalette.borderFor(context).withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 112,
                          height: 112,
                          child: CircularProgressIndicator(
                            value: calorieProgress,
                            strokeWidth: 9,
                            backgroundColor: AppPalette.borderFor(
                              context,
                            ).withValues(alpha: 0.45),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppPalette.accent,
                            ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              total.calories.toStringAsFixed(0),
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    color: AppPalette.inkFor(context),
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            Text(
                              'kcal',
                              style: secondaryTextStyle(
                                context,
                                size: 12,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Target: ${profile.goalCalories} kcal',
                      style: secondaryTextStyle(
                        context,
                        size: 13,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _MacroProgressRow(
                      label: 'Protein',
                      current: total.protein,
                      goal: profile.goalProtein,
                      color: AppPalette.protein,
                    ),
                    _MacroProgressRow(
                      label: 'Carbs',
                      current: total.carbs,
                      goal: profile.goalCarbs,
                      color: AppPalette.carb,
                    ),
                    _MacroProgressRow(
                      label: 'Fat',
                      current: total.fat,
                      goal: profile.goalFat,
                      color: AppPalette.fat,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MiniFactChip(
                          label: 'Fiber ${total.fiber.toStringAsFixed(1)}g',
                        ),
                        _MiniFactChip(
                          label: 'Sugar ${total.sugar.toStringAsFixed(1)}g',
                        ),
                        _MiniFactChip(
                          label: 'Sodium ${total.sodium.toStringAsFixed(0)}mg',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                "Bao's thought process",
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppPalette.inkFor(context),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppPalette.bgTopFor(context).withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppPalette.borderFor(context).withValues(alpha: 0.6),
                  ),
                ),
                child: Text(
                  overallThought,
                  style: secondaryTextStyle(
                    context,
                    size: 14,
                    color: AppPalette.inkFor(context),
                    weight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Logged Items',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppPalette.inkFor(context),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              ...entries.map((entry) {
                final n = entry.analysis!;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppPalette.bgTopFor(context).withValues(alpha: 0.58),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppPalette.borderFor(
                        context,
                      ).withValues(alpha: 0.65),
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onEntryTap(entry),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              AppConfig.appIconAsset,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.text,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: AppPalette.inkFor(context),
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'P ${n.protein.toStringAsFixed(0)}g  •  C ${n.carbs.toStringAsFixed(0)}g  •  F ${n.fat.toStringAsFixed(0)}g',
                                  style: secondaryTextStyle(
                                    context,
                                    size: 12,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${n.calories.toStringAsFixed(0)} cal',
                            style: secondaryTextStyle(
                              context,
                              size: 14,
                              color: AppPalette.accent,
                              weight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            CupertinoIcons.chevron_right,
                            size: 14,
                            color: AppPalette.mutedFor(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _MacroProgressRow extends StatelessWidget {
  const _MacroProgressRow({
    required this.label,
    required this.current,
    required this.goal,
    required this.color,
  });

  final String label;
  final double current;
  final double goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = goal <= 0 ? 0.0 : (current / goal).clamp(0, 1).toDouble();

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: secondaryTextStyle(
                context,
                size: 12,
                weight: FontWeight.w700,
                color: AppPalette.inkFor(context),
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 7,
                value: progress,
                backgroundColor: AppPalette.borderFor(
                  context,
                ).withValues(alpha: 0.5),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${current.toStringAsFixed(0)}/${goal.toStringAsFixed(0)}g',
            style: secondaryTextStyle(
              context,
              size: 12,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryNutritionSheet extends StatelessWidget {
  const _EntryNutritionSheet({required this.entry});

  final FoodEntry entry;

  @override
  Widget build(BuildContext context) {
    final nutrition = entry.analysis!;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppPalette.surfaceFor(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            children: [
              Center(
                child: Container(
                  width: 46,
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
                      'Food Details',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: AppPalette.inkFor(context),
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(CupertinoIcons.xmark_circle_fill),
                    color: AppPalette.mutedFor(context),
                  ),
                ],
              ),
              Text(
                entry.text,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppPalette.inkFor(context),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppPalette.bgTopFor(context).withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppPalette.borderFor(
                      context,
                    ).withValues(alpha: 0.65),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            AppConfig.appIconAsset,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${nutrition.calories.toStringAsFixed(0)} kcal',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: AppPalette.inkFor(context),
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            Text(
                              'Estimated from ${nutrition.sourceCount} source(s)',
                              style: secondaryTextStyle(
                                context,
                                size: 12,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _MacroMini(
                            label: 'Protein',
                            value: '${nutrition.protein.toStringAsFixed(1)} g',
                            color: AppPalette.protein,
                          ),
                        ),
                        Expanded(
                          child: _MacroMini(
                            label: 'Carbs',
                            value: '${nutrition.carbs.toStringAsFixed(1)} g',
                            color: AppPalette.carb,
                          ),
                        ),
                        Expanded(
                          child: _MacroMini(
                            label: 'Fat',
                            value: '${nutrition.fat.toStringAsFixed(1)} g',
                            color: AppPalette.fat,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MiniFactChip(
                          label: 'Fiber ${nutrition.fiber.toStringAsFixed(1)}g',
                        ),
                        _MiniFactChip(
                          label: 'Sugar ${nutrition.sugar.toStringAsFixed(1)}g',
                        ),
                        _MiniFactChip(
                          label:
                              'Sodium ${nutrition.sodium.toStringAsFixed(0)}mg',
                        ),
                        _MiniFactChip(
                          label:
                              'Confidence ${nutrition.confidence.toUpperCase()}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (nutrition.items.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Breakdown',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppPalette.inkFor(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                ...nutrition.items.map(
                  (item) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    decoration: BoxDecoration(
                      color: AppPalette.bgTopFor(
                        context,
                      ).withValues(alpha: 0.56),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppPalette.borderFor(
                          context,
                        ).withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: AppPalette.inkFor(context),
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              Text(
                                'P ${item.protein.toStringAsFixed(0)}g  •  C ${item.carbs.toStringAsFixed(0)}g  •  F ${item.fat.toStringAsFixed(0)}g',
                                style: secondaryTextStyle(context, size: 11),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${item.calories.toStringAsFixed(0)} kcal',
                          style: secondaryTextStyle(
                            context,
                            size: 13,
                            color: AppPalette.accent,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (nutrition.summary.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  "Bao's thought process",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppPalette.inkFor(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppPalette.bgTopFor(context).withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppPalette.borderFor(
                        context,
                      ).withValues(alpha: 0.6),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              AppConfig.appIconAsset,
                              width: 30,
                              height: 30,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Evidence-driven nutrition estimate',
                            style: secondaryTextStyle(
                              context,
                              size: 12,
                              color: AppPalette.mutedFor(context),
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        nutrition.summary,
                        style: secondaryTextStyle(
                          context,
                          size: 14,
                          color: AppPalette.inkFor(context),
                          weight: FontWeight.w600,
                          height: 1.38,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _MacroMini extends StatelessWidget {
  const _MacroMini({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppPalette.inkFor(context),
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: secondaryTextStyle(
            context,
            size: 12,
            color: color,
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _MiniFactChip extends StatelessWidget {
  const _MiniFactChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppPalette.surfaceFor(context).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppPalette.borderFor(context)),
      ),
      child: Text(
        label,
        style: secondaryTextStyle(
          context,
          size: 12,
          color: AppPalette.inkFor(context),
          weight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StreakHeatmapSheet extends StatelessWidget {
  const _StreakHeatmapSheet({
    required this.streakCount,
    required this.loggedDates,
  });

  final int streakCount;
  final Set<DateTime> loggedDates;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final start = today.subtract(const Duration(days: 55));
    final days = List<DateTime>.generate(
      56,
      (index) => start.add(Duration(days: index)),
    );
    final loggedKeys = loggedDates.map(_dateKey).toSet();
    final loggedInWindow = days
        .where((day) => loggedKeys.contains(_dateKey(day)))
        .length;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppPalette.surfaceFor(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            children: [
              Center(
                child: Container(
                  width: 46,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppPalette.borderFor(context),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Streak',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppPalette.inkFor(context),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.warning.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '🔥 $streakCount day streak',
                      style: secondaryTextStyle(
                        context,
                        size: 12,
                        color: AppPalette.inkFor(context),
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$loggedInWindow logged days · 8 weeks',
                    style: secondaryTextStyle(
                      context,
                      size: 12,
                      weight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GridView.builder(
                itemCount: days.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 5,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, index) {
                  final day = days[index];
                  final logged = loggedKeys.contains(_dateKey(day));
                  final isToday = DateUtils.isSameDay(day, today);

                  return _HeatCell(date: day, logged: logged, isToday: isToday);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _dateKey(DateTime value) {
    final normalized = DateUtils.dateOnly(value);
    final month = normalized.month.toString().padLeft(2, '0');
    final day = normalized.day.toString().padLeft(2, '0');
    return '${normalized.year}-$month-$day';
  }
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({
    required this.date,
    required this.logged,
    required this.isToday,
  });

  final DateTime date;
  final bool logged;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final baseColor = logged
        ? AppPalette.warning.withValues(alpha: 0.64)
        : AppPalette.borderFor(context).withValues(alpha: 0.16);

    return Tooltip(
      message:
          '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} ${logged ? 'logged' : 'no log'}',
      child: Container(
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isToday
                ? AppPalette.accent.withValues(alpha: 0.75)
                : Colors.transparent,
            width: 1.2,
          ),
        ),
      ),
    );
  }
}
