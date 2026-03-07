import 'package:flutter/material.dart';

import '../../models/meal_models.dart';

class ManualMealBoard extends StatelessWidget {
  const ManualMealBoard({
    super.key,
    required this.plan,
    required this.isBusy,
    required this.onApplyRefine,
    required this.onSelectMeal,
  });

  final MealPlan plan;
  final bool isBusy;
  final ValueChanged<QuickAction> onApplyRefine;
  final ValueChanged<String> onSelectMeal;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              plan.title,
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(plan.summary, style: textTheme.bodyLarge),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: plan.quickActions
                  .map(
                    (action) => ActionChip(
                      label: Text(action.label),
                      onPressed: isBusy ? null : () => onApplyRefine(action),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
            for (final meal in plan.meals) ...<Widget>[
              _MealPreviewCard(
                meal: meal,
                isBusy: isBusy,
                onSelectMeal: onSelectMeal,
              ),
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }
}

class _MealPreviewCard extends StatelessWidget {
  const _MealPreviewCard({
    required this.meal,
    required this.isBusy,
    required this.onSelectMeal,
  });

  final MealOption meal;
  final bool isBusy;
  final ValueChanged<String> onSelectMeal;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF5),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE6D7C2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  meal.name,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text('${meal.cookMinutes} min', style: textTheme.labelLarge),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${meal.cuisine} • ${meal.difficulty}',
            style: textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF7C6556),
            ),
          ),
          const SizedBox(height: 10),
          Text(meal.whyThisFits, style: textTheme.bodyMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: meal.ingredientsUsed
                .map((ingredient) => Chip(label: Text(ingredient)))
                .toList(),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: isBusy ? null : () => onSelectMeal(meal.id),
            child: const Text('Pick this'),
          ),
        ],
      ),
    );
  }
}
