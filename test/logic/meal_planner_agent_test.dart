import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import 'package:fridge_meal_planner/src/config/env.dart';
import 'package:fridge_meal_planner/src/data/recipe_repository.dart';
import 'package:fridge_meal_planner/src/data/sample_meal_plan.dart';
import 'package:fridge_meal_planner/src/logic/meal_plan_schema.dart';
import 'package:fridge_meal_planner/src/logic/meal_planner_agent.dart';

void main() {
  late MealPlannerAgentService service;

  setUp(() {
    service = MealPlannerAgentService(
      env: const EnvConfig(geminiApiKey: ''),
      repository: RecipeRepository(
        loadString: (assetPath) => File(assetPath).readAsString(),
      ),
      onTrace: (_) {},
    );
  });

  test('findMealCandidates prioritizes strong pantry matches', () async {
    final result = await service.findMealCandidates(
      ingredients: '계란, 양파, 김치, 밥',
      mood: '든든한 매콤한 집밥',
      timeBudget: 20,
      servings: 2,
      dietaryMode: 'omnivore',
    );

    final matches = (result['matches'] as List<Object?>)
        .cast<Map<Object?, Object?>>();
    expect(matches, isNotEmpty);
    expect(matches.first['id'], 'kimchi_fried_rice');
  });

  test('suggestSubstitutions filters vegetarian-incompatible options', () {
    final result = service.suggestSubstitutions(
      ingredient: '간장',
      dietaryMode: 'vegetarian',
    );

    final substitutions = (result['substitutions'] as List<Object?>)
        .cast<String>();
    expect(substitutions, isNot(contains('굴소스')));
    expect(substitutions, contains('쯔유'));
  });

  test(
    'mealPlanSchema validates sample plan and rejects malformed payload',
    () async {
      final validErrors = await mealPlanSchema.validate(
        sampleMealPlan.toJson(),
      );
      expect(validErrors, isEmpty);

      final invalidErrors = await mealPlanSchema.validate(<String, Object?>{
        'title': 'broken',
        'summary': 'missing required collections',
      });
      expect(invalidErrors, isNotEmpty);
    },
  );
}
