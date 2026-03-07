import 'package:flutter/material.dart';

import '../logic/meal_planner_controller.dart';
import 'widgets/manual_meal_board.dart';
import 'widgets/trace_panel.dart';

class MealPlannerHomePage extends StatefulWidget {
  const MealPlannerHomePage({super.key, required this.controller});

  final MealPlannerController controller;

  @override
  State<MealPlannerHomePage> createState() => _MealPlannerHomePageState();
}

class _MealPlannerHomePageState extends State<MealPlannerHomePage> {
  late final TextEditingController _ingredientsController;
  late final TextEditingController _moodController;

  @override
  void initState() {
    super.initState();
    _ingredientsController = TextEditingController(
      text: widget.controller.request.ingredients,
    );
    _moodController = TextEditingController(
      text: widget.controller.request.mood,
    );
  }

  @override
  void dispose() {
    _ingredientsController.dispose();
    _moodController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final request = widget.controller.request;
        final isWide = MediaQuery.sizeOf(context).width >= 1100;

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Color(0xFFFFF3DD),
                  Color(0xFFF7E8D6),
                  Color(0xFFF2EEE7),
                ],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Fridge Meal Planner',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Starter 브랜치입니다. 현재는 shell + sample preview만 있고, 다음 체크포인트에서 GenUI surface와 ADK runner를 연결합니다.',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 24),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                child: _ComposerPanel(
                                  controller: widget.controller,
                                  ingredientsController: _ingredientsController,
                                  moodController: _moodController,
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                child: Column(
                                  children: <Widget>[
                                    ManualMealBoard(
                                      plan: widget.controller.plan,
                                    ),
                                    const SizedBox(height: 20),
                                    TracePanel(
                                      entries: widget.controller.traceEntries,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        else
                          Column(
                            children: <Widget>[
                              _ComposerPanel(
                                controller: widget.controller,
                                ingredientsController: _ingredientsController,
                                moodController: _moodController,
                              ),
                              const SizedBox(height: 20),
                              ManualMealBoard(plan: widget.controller.plan),
                              const SizedBox(height: 20),
                              TracePanel(
                                entries: widget.controller.traceEntries,
                              ),
                            ],
                          ),
                        const SizedBox(height: 20),
                        if (widget.controller.statusMessage case final message?)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.82),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Text(
                              message,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: <Widget>[
                            _MetaChip(
                              label: 'API Key',
                              value: widget.controller.env.hasApiKey
                                  ? 'configured'
                                  : 'missing',
                            ),
                            _MetaChip(
                              label: 'Servings',
                              value: '${request.servings}',
                            ),
                            _MetaChip(
                              label: 'Budget',
                              value: '${request.timeBudget} min',
                            ),
                            _MetaChip(
                              label: 'Diet',
                              value: request.dietaryMode,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ComposerPanel extends StatelessWidget {
  const _ComposerPanel({
    required this.controller,
    required this.ingredientsController,
    required this.moodController,
  });

  final MealPlannerController controller;
  final TextEditingController ingredientsController;
  final TextEditingController moodController;

  @override
  Widget build(BuildContext context) {
    final request = controller.request;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Tonight\'s Fridge Brief',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'TODO(codelab): checkpoint-1에서 입력 흐름을 정리하고, checkpoint-3에서 이 폼이 ADK request의 실제 입력이 됩니다.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: ingredientsController,
              maxLines: 4,
              onChanged: controller.updateIngredients,
              decoration: const InputDecoration(
                labelText: '냉장고 재료',
                hintText: '예: 계란, 양파, 김치, 두부',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: moodController,
              onChanged: controller.updateMood,
              decoration: const InputDecoration(
                labelText: '오늘의 무드',
                hintText: '예: 든든하고 매콤하게',
              ),
            ),
            const SizedBox(height: 20),
            Text('Time budget', style: Theme.of(context).textTheme.titleMedium),
            Slider(
              value: request.timeBudget.toDouble(),
              min: 10,
              max: 40,
              divisions: 6,
              label: '${request.timeBudget} min',
              onChanged: (value) => controller.updateTimeBudget(value.round()),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Text(
                  'Servings',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: request.servings > 1
                      ? () => controller.updateServings(request.servings - 1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('${request.servings}'),
                IconButton(
                  onPressed: () =>
                      controller.updateServings(request.servings + 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  <String>[
                    'omnivore',
                    'vegetarian',
                    'protein-heavy',
                    'light',
                  ].map((mode) {
                    final selected = request.dietaryMode == mode;
                    return ChoiceChip(
                      label: Text(mode),
                      selected: selected,
                      onSelected: (_) => controller.updateDietaryMode(mode),
                    );
                  }).toList(),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: controller.isLoading ? null : controller.planMeals,
              child: Text(
                controller.isLoading ? 'Planning…' : 'Run Starter TODO Flow',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$label ',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          Text(value, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}
