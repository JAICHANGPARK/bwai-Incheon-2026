import 'package:flutter/material.dart';
import 'package:genui/genui.dart';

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
    widget.controller.addListener(_syncTextControllers);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncTextControllers);
    _ingredientsController.dispose();
    _moodController.dispose();
    super.dispose();
  }

  void _syncTextControllers() {
    final request = widget.controller.request;
    if (_ingredientsController.text != request.ingredients) {
      _ingredientsController.value = _ingredientsController.value.copyWith(
        text: request.ingredients,
        selection: TextSelection.collapsed(offset: request.ingredients.length),
      );
    }
    if (_moodController.text != request.mood) {
      _moodController.value = _moodController.value.copyWith(
        text: request.mood,
        selection: TextSelection.collapsed(offset: request.mood.length),
      );
    }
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
                          'checkpoint-4-events입니다. refine action과 meal selection이 이제 실제 request 변경과 ADK rerun으로 이어지고, manual fallback board도 같은 액션을 공유합니다.',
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
                                    _ResultStageCard(
                                      hasApiKey:
                                          widget.controller.env.hasApiKey,
                                    ),
                                    const SizedBox(height: 20),
                                    _ResultBoard(controller: widget.controller),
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
                              _ResultStageCard(
                                hasApiKey: widget.controller.env.hasApiKey,
                              ),
                              const SizedBox(height: 20),
                              _ResultBoard(controller: widget.controller),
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
              '이 단계에서는 이벤트 루프까지 닫습니다. 버튼, quick action, meal 선택 모두 같은 planner 실행 경로를 타고 request와 plan을 함께 갱신합니다.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  const <String>[
                    '퇴근 후 20분 집밥',
                    '비 오는 날 따뜻한 메뉴',
                    '장보기 없이 해결',
                  ].map((preset) {
                    return ActionChip(label: Text(preset), onPressed: null);
                  }).toList(),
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
            Text(
              'Preference lane',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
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
              child: Text(controller.isLoading ? 'Replanning…' : 'Run Planner'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultStageCard extends StatelessWidget {
  const _ResultStageCard({required this.hasApiKey});

  final bool hasApiKey;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFFFE6D7),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.auto_awesome_outlined),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Result panel status',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasApiKey
                        ? 'Gemini key is ready. 이 브랜치에서는 GenUI action이 곧바로 ADK rerun으로 연결됩니다.'
                        : 'API key가 없어도 manual fallback board에서 같은 refine/selection 액션 흐름을 시험할 수 있습니다.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultBoard extends StatelessWidget {
  const _ResultBoard({required this.controller});

  final MealPlannerController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.canRenderGenUi) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: GenUiSurface(
            host: controller.genUiHost!,
            surfaceId: controller.activeSurfaceId!,
            defaultBuilder: (_) => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
          ),
        ),
      );
    }

    if (controller.isInitializingGenUi) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return ManualMealBoard(
      plan: controller.plan,
      isBusy: controller.isLoading,
      onApplyRefine: controller.applyQuickAction,
      onSelectMeal: controller.selectMeal,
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
