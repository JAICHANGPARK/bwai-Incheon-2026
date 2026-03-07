import 'dart:io';

import 'package:adk_dart/adk_dart.dart';
import 'package:fridge_meal_planner/src/data/recipe_repository.dart';

Future<void> main(List<String> args) async {
  final config = PreviewConfig.fromArgs(args);
  final repository = RecipeRepository(
    loadString: (assetPath) => File(assetPath).readAsString(),
  );

  final preview = PreviewMealPlanner(repository: repository);
  final runner = InMemoryRunner(
    appName: 'fridge_meal_planner_preview',
    agent: Agent(
      name: 'MealPlannerPreviewAgent',
      description: 'Presenter-side ADK preview for fridge meal tools.',
      instruction:
          'Always inspect meal candidates first. If a top candidate has a missing ingredient, check substitutions before summarizing.',
      model: PreviewMealModel(config: config),
      tools: <Object>[
        FunctionTool(
          name: 'findMealCandidates',
          description: 'Score local recipe candidates for the current pantry.',
          func: preview.findMealCandidates,
        ),
        FunctionTool(
          name: 'suggestSubstitutions',
          description: 'Suggest substitutions for a missing ingredient.',
          func: preview.suggestSubstitutions,
        ),
      ],
    ),
  );

  final session = await runner.sessionService.createSession(
    appName: runner.appName,
    userId: 'preview_user',
    sessionId: 'preview_session',
  );

  stdout.writeln('Fridge Meal Planner ADK preview');
  stdout.writeln('ingredients: ${config.ingredients}');
  stdout.writeln('mood: ${config.mood}');
  stdout.writeln('time budget: ${config.timeBudget} min');
  stdout.writeln('servings: ${config.servings}');
  stdout.writeln('diet: ${config.dietaryMode}');
  stdout.writeln('');

  await for (final event in runner.runAsync(
    userId: 'preview_user',
    sessionId: session.id,
    newMessage: Content.userText('Preview this pantry plan.'),
  )) {
    for (final call in event.getFunctionCalls()) {
      stdout.writeln('[tool-call] ${call.name} ${call.args}');
    }
    for (final response in event.getFunctionResponses()) {
      stdout.writeln('[tool-result] ${response.name} ${response.response}');
    }

    final text =
        event.content?.parts
            .where((part) => part.text != null)
            .map((part) => part.text!)
            .join(' ')
            .trim() ??
        '';
    if (text.isNotEmpty) {
      stdout.writeln('[${event.author}] $text');
    }
  }
}

class PreviewConfig {
  const PreviewConfig({
    required this.ingredients,
    required this.mood,
    required this.timeBudget,
    required this.servings,
    required this.dietaryMode,
  });

  factory PreviewConfig.fromArgs(List<String> args) {
    final values = <String, String>{};
    for (var index = 0; index < args.length; index += 1) {
      final arg = args[index];
      if (!arg.startsWith('--') || index + 1 >= args.length) {
        continue;
      }
      values[arg.substring(2)] = args[index + 1];
      index += 1;
    }

    return PreviewConfig(
      ingredients: values['ingredients'] ?? '계란, 양파, 김치, 밥',
      mood: values['mood'] ?? '든든하고 매콤한 집밥',
      timeBudget: int.tryParse(values['time'] ?? '') ?? 20,
      servings: int.tryParse(values['servings'] ?? '') ?? 2,
      dietaryMode: values['diet'] ?? 'omnivore',
    );
  }

  final String ingredients;
  final String mood;
  final int timeBudget;
  final int servings;
  final String dietaryMode;
}

class PreviewMealModel extends BaseLlm {
  PreviewMealModel({required this.config}) : super(model: 'preview-meal-model');

  final PreviewConfig config;

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    final substitutionResponse = _lastToolResponse(
      request,
      'suggestSubstitutions',
    );
    final candidateResponse = _lastToolResponse(request, 'findMealCandidates');

    if (substitutionResponse != null && candidateResponse != null) {
      yield LlmResponse(
        content: Content.modelText(
          _buildSummary(
            candidateResponse.response,
            substitutionResponse.response,
          ),
        ),
      );
      return;
    }

    if (candidateResponse != null) {
      final matches =
          (candidateResponse.response['matches'] as List<Object?>? ?? const [])
              .cast<Map<Object?, Object?>>();
      if (matches.isNotEmpty) {
        final firstMissing =
            (matches.first['missingIngredients'] as List<Object?>? ?? const [])
                .cast<String>();
        if (firstMissing.isNotEmpty) {
          yield LlmResponse(
            content: Content(
              role: 'model',
              parts: <Part>[
                Part.fromFunctionCall(
                  name: 'suggestSubstitutions',
                  args: <String, Object>{
                    'ingredient': firstMissing.first,
                    'dietaryMode': config.dietaryMode,
                  },
                ),
              ],
            ),
          );
          return;
        }
      }

      yield LlmResponse(
        content: Content.modelText(
          _buildSummary(candidateResponse.response, null),
        ),
      );
      return;
    }

    yield LlmResponse(
      content: Content(
        role: 'model',
        parts: <Part>[
          Part.fromFunctionCall(
            name: 'findMealCandidates',
            args: <String, Object>{
              'ingredients': config.ingredients,
              'mood': config.mood,
              'timeBudget': config.timeBudget,
              'servings': config.servings,
              'dietaryMode': config.dietaryMode,
            },
          ),
        ],
      ),
    );
  }

  FunctionResponse? _lastToolResponse(LlmRequest request, String name) {
    for (
      var contentIndex = request.contents.length - 1;
      contentIndex >= 0;
      contentIndex -= 1
    ) {
      final content = request.contents[contentIndex];
      for (
        var partIndex = content.parts.length - 1;
        partIndex >= 0;
        partIndex -= 1
      ) {
        final response = content.parts[partIndex].functionResponse;
        if (response != null && response.name == name) {
          return response;
        }
      }
    }
    return null;
  }

  String _buildSummary(
    Map<String, Object?> candidatePayload,
    Map<String, Object?>? substitutionPayload,
  ) {
    final matches = (candidatePayload['matches'] as List<Object?>? ?? const [])
        .cast<Map<Object?, Object?>>();
    final lines = <String>[
      'Top local matches:',
      for (final match in matches.take(3))
        '- ${match['name']} (${match['cookMinutes']} min, missing: ${((match['missingIngredients'] as List<Object?>? ?? const []).cast<String>()).join(', ')})',
    ];

    if (substitutionPayload != null) {
      final options =
          (substitutionPayload['substitutions'] as List<Object?>? ?? const [])
              .cast<String>()
              .join(', ');
      lines.add(
        'Substitution hint for ${substitutionPayload['ingredient']}: $options',
      );
    }

    return lines.join('\n');
  }
}

class PreviewMealPlanner {
  PreviewMealPlanner({required this.repository});

  final RecipeRepository repository;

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
            'cookMinutes': recipe['cookMinutes'],
            'missingIngredients': missing,
          };
        }).toList()..sort(
          (left, right) =>
              (right['score'] as int).compareTo(left['score'] as int),
        );

    return <String, Object?>{
      'normalizedIngredients': normalizedIngredients,
      'servings': servings,
      'matches': scored.take(3).toList(),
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
}
