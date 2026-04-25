import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intake_food_journal/app_theme.dart';
import 'package:intake_food_journal/controllers/journal_controller.dart';
import 'package:intake_food_journal/models/food_entry.dart';

class SavedMealsPage extends StatefulWidget {
  const SavedMealsPage({required this.controller, super.key});

  final JournalController controller;

  @override
  State<SavedMealsPage> createState() => _SavedMealsPageState();
}

class _SavedMealsPageState extends State<SavedMealsPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final meals = widget.controller.savedMeals(
          search: _searchController.text,
        );

        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppPalette.bgTopFor(context),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            title: Text(
              'Saved Meals',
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
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppPalette.surfaceFor(
                          context,
                        ).withValues(alpha: 0.58),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppPalette.borderFor(
                            context,
                          ).withValues(alpha: 0.45),
                        ),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 13,
                          color: AppPalette.inkFor(context),
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search meals',
                          hintStyle: secondaryTextStyle(context, size: 12),
                          prefixIcon: const Icon(
                            CupertinoIcons.search,
                            size: 18,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: meals.isEmpty
                          ? _SavedMealsEmptyState()
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              itemCount: meals.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final meal = meals[index];
                                return _SavedMealTile(
                                  entry: meal,
                                  onAdd: () => widget.controller
                                      .addSavedMealToToday(meal),
                                  onDelete: () => widget.controller
                                      .deleteSavedMeal(meal.text),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SavedMealTile extends StatelessWidget {
  const _SavedMealTile({
    required this.entry,
    required this.onAdd,
    required this.onDelete,
  });

  final FoodEntry entry;
  final VoidCallback onAdd;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final nutrition = entry.analysis;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppPalette.surfaceFor(context).withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppPalette.borderFor(context).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 14,
                    color: AppPalette.inkFor(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (nutrition != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '🔥 ${nutrition.calories.toStringAsFixed(0)} kcal',
                    style: secondaryTextStyle(
                      context,
                      size: 11,
                      color: AppPalette.accent,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'P ${nutrition.protein.toStringAsFixed(0)}  C ${nutrition.carbs.toStringAsFixed(0)}  F ${nutrition.fat.toStringAsFixed(0)}',
                    style: secondaryTextStyle(
                      context,
                      size: 11,
                      color: AppPalette.mutedFor(context),
                      weight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            children: [
              IconButton(
                onPressed: onAdd,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  CupertinoIcons.add_circled_solid,
                  color: AppPalette.accent,
                  size: 20,
                ),
              ),
              const SizedBox(height: 2),
              IconButton(
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  CupertinoIcons.trash,
                  color: AppPalette.danger,
                  size: 18,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SavedMealsEmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: AppPalette.surfaceFor(context).withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppPalette.borderFor(context).withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.star,
              size: 20,
              color: AppPalette.mutedFor(context),
            ),
            const SizedBox(height: 8),
            Text(
              'No saved meals yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 14,
                color: AppPalette.inkFor(context),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap the star on a journal row to save it.',
              textAlign: TextAlign.center,
              style: secondaryTextStyle(
                context,
                size: 11,
                color: AppPalette.mutedFor(context),
                weight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
