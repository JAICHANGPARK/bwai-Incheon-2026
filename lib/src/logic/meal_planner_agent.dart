import 'package:flutter_adk/flutter_adk.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import '../config/env.dart';
import '../data/recipe_repository.dart';
import '../models/meal_models.dart';
import 'meal_plan_schema.dart';

class MealPlannerAgentService {
  MealPlannerAgentService({
    required this.env,
    required this.repository,
    required this.onTrace,
  });

  final EnvConfig env;
  final RecipeRepository repository;
  final void Function(TraceEntry entry) onTrace;

  InMemoryRunner? _runner;

  Future<MealPlan> planMeals(MealRequest request, {String? deltaPrompt}) async {
    final runner = await _ensureRunner();
    final sessionId = 'session_${DateTime.now().microsecondsSinceEpoch}';
    final session = await runner.sessionService.createSession(
      appName: runner.appName,
      userId: 'workshop_user',
      sessionId: sessionId,
    );

    onTrace(
      TraceEntry(
        phase: 'adk',
        message: 'Runner session created.',
        details: 'session=${session.id}, model=${_adkModelName()}',
      ),
    );

    await for (final Event event in runner.runAsync(
      userId: 'workshop_user',
      sessionId: session.id,
      newMessage: Content.userText(_buildPrompt(request, deltaPrompt)),
    )) {
      for (final call in event.getFunctionCalls()) {
        onTrace(
          TraceEntry(
            phase: 'tool-call',
            message: call.name,
            details: '${call.args}',
          ),
        );
      }
      for (final response in event.getFunctionResponses()) {
        onTrace(
          TraceEntry(
            phase: 'tool-result',
            message: response.name,
            details: '${response.response}',
          ),
        );
      }
      final text =
          event.content?.parts
              .where((part) => part.text != null)
              .map((part) => part.text!)
              .join(' ')
              .trim() ??
          '';
      if (text.isNotEmpty && event.author == 'MealPlannerAgent') {
        onTrace(
          TraceEntry(
            phase: 'model',
            message: 'Structured response emitted.',
            details: text,
          ),
        );
      }
    }

    final updatedSession = await runner.sessionService.getSession(
      appName: runner.appName,
      userId: 'workshop_user',
      sessionId: session.id,
    );

    final payload = updatedSession?.state['mealPlan'];
    if (payload is! Map) {
      throw StateError('ADK did not persist a structured mealPlan payload.');
    }

    final normalized = payload.map((key, value) => MapEntry('$key', value));
    final errors = await mealPlanSchema.validate(normalized);
    if (errors.isNotEmpty) {
      throw FormatException(
        'MealPlan validation failed: ${errors.map((error) => error.details).join(' | ')}',
      );
    }

    return MealPlan.fromJson(normalized);
  }

  Future<InMemoryRunner> _ensureRunner() async {
    if (_runner != null) {
      return _runner!;
    }

    final agent = Agent(
      name: 'MealPlannerAgent',
      model: Gemini(
        model: _adkModelName(),
        environment: <String, String>{'GEMINI_API_KEY': env.geminiApiKey},
      ),
      instruction: '''
You are a practical fridge meal planner.

Rules:
- Always call findMealCandidates first.
- Use suggestSubstitutions only for ingredients that remain missing in your final top picks.
- Return exactly one JSON object matching the provided schema.
- Keep all meal names grounded in the tool results.
- Produce exactly 3 meals and exactly 4 quick actions.
- quickActions should be practical refinements like faster, heartier, no-shopping, or spicier.
''',
      tools: <Object>[
        FunctionTool(
          func: _findMealCandidates,
          name: 'findMealCandidates',
          description:
              'Find candidate recipes from pantry ingredients, time budget, mood, servings, and diet.',
        ),
        FunctionTool(
          func: _suggestSubstitutions,
          name: 'suggestSubstitutions',
          description:
              'Suggest practical substitutions for a missing ingredient.',
        ),
      ],
      outputSchema: mealPlanSchema.value,
      outputKey: 'mealPlan',
    );

    _runner = InMemoryRunner(
      agent: agent,
      appName: 'fridge_meal_planner_workshop',
    );
    return _runner!;
  }

  String _buildPrompt(MealRequest request, String? deltaPrompt) {
    final extraInstruction = (deltaPrompt == null || deltaPrompt.trim().isEmpty)
        ? ''
        : '\nAdditional refinement: ${deltaPrompt.trim()}';
    return '''
Pantry ingredients: ${request.ingredients}
Mood: ${request.mood}
Time budget: ${request.timeBudget} minutes
Servings: ${request.servings}
Dietary mode: ${request.dietaryMode}$extraInstruction

Plan tonight's meal options for this exact situation.
''';
  }

  String _adkModelName() {
    return env.modelName.startsWith('models/')
        ? env.modelName.replaceFirst('models/', '')
        : env.modelName;
  }

  Future<Map<String, Object?>> findMealCandidates({
    required String ingredients,
    required String mood,
    required int timeBudget,
    required int servings,
    required String dietaryMode,
  }) async {
    final normalizedIngredients = await repository.normalizeIngredients(
      ingredients,
    );
    final recipes = await repository.loadRecipes();

    final scored =
        recipes.map((recipe) {
          final core = (recipe['coreIngredients'] as List<Object?>)
              .cast<String>();
          final moods = (recipe['moods'] as List<Object?>).cast<String>();
          final dietaryTags = (recipe['dietaryTags'] as List<Object?>)
              .cast<String>();
          final matched = core
              .where((ingredient) => normalizedIngredients.contains(ingredient))
              .toList();
          final missing = core
              .where(
                (ingredient) => !normalizedIngredients.contains(ingredient),
              )
              .toList();
          final moodScore = moods.where((tag) => mood.contains(tag)).length;
          final dietPenalty =
              dietaryMode == 'vegetarian' && !dietaryTags.contains('vegetarian')
              ? 4
              : 0;
          final timePenalty =
              ((recipe['cookMinutes'] as num).toInt() - timeBudget).clamp(
                0,
                99,
              );
          final score =
              (matched.length * 4) -
              (missing.length * 2) +
              moodScore -
              dietPenalty -
              timePenalty;

          return <String, Object?>{
            'score': score,
            'id': recipe['id'],
            'name': recipe['name'],
            'cuisine': recipe['cuisine'],
            'cookMinutes': recipe['cookMinutes'],
            'difficulty': recipe['difficulty'],
            'ingredientsUsed': matched,
            'missingIngredients': missing,
            'summary': recipe['summary'],
            'stepsPreview': recipe['steps'],
          };
        }).toList()..sort(
          (left, right) =>
              (right['score'] as int).compareTo(left['score'] as int),
        );

    return <String, Object?>{
      'normalizedIngredients': normalizedIngredients,
      'mood': mood,
      'servings': servings,
      'matches': scored.take(5).toList(),
    };
  }

  Map<String, Object?> suggestSubstitutions({
    required String ingredient,
    String? dietaryMode,
  }) {
    const substitutions = <String, List<String>>{
      '참기름': <String>['버터', '식용유', '들기름'],
      '간장': <String>['소금', '굴소스', '쯔유'],
      '치즈': <String>['계란', '두부', '우유'],
      '대파': <String>['양파', '쪽파', '부추'],
    };

    final options = substitutions[ingredient] ?? <String>['생략 가능'];
    final filtered = dietaryMode == 'vegetarian'
        ? options.where((item) => item != '굴소스').toList()
        : options;

    return <String, Object?>{
      'ingredient': ingredient,
      'substitutions': filtered,
    };
  }

  Future<Map<String, Object?>> _findMealCandidates({
    required String ingredients,
    required String mood,
    required int timeBudget,
    required int servings,
    required String dietaryMode,
  }) async {
    return findMealCandidates(
      ingredients: ingredients,
      mood: mood,
      timeBudget: timeBudget,
      servings: servings,
      dietaryMode: dietaryMode,
    );
  }

  Map<String, Object?> _suggestSubstitutions({
    required String ingredient,
    String? dietaryMode,
  }) {
    return suggestSubstitutions(
      ingredient: ingredient,
      dietaryMode: dietaryMode,
    );
  }
}
