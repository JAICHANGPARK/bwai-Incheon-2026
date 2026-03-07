import 'package:json_schema_builder/json_schema_builder.dart';

final Schema mealPlanSchema = S.object(
  title: 'MealPlan',
  properties: <String, Schema>{
    'title': S.string(),
    'summary': S.string(),
    'heroTone': S.string(),
    'meals': S.list(
      minItems: 3,
      maxItems: 3,
      items: S.object(
        properties: <String, Schema>{
          'id': S.string(),
          'name': S.string(),
          'cuisine': S.string(),
          'cookMinutes': S.integer(),
          'difficulty': S.string(),
          'ingredientsUsed': S.list(items: S.string()),
          'missingIngredients': S.list(items: S.string()),
          'stepsPreview': S.list(items: S.string()),
          'whyThisFits': S.string(),
        },
        required: <String>[
          'id',
          'name',
          'cuisine',
          'cookMinutes',
          'difficulty',
          'ingredientsUsed',
          'missingIngredients',
          'stepsPreview',
          'whyThisFits',
        ],
      ),
    ),
    'shoppingShortfall': S.list(
      items: S.object(
        properties: <String, Schema>{'name': S.string(), 'reason': S.string()},
        required: <String>['name', 'reason'],
      ),
    ),
    'quickActions': S.list(
      minItems: 4,
      maxItems: 4,
      items: S.object(
        properties: <String, Schema>{
          'id': S.string(),
          'label': S.string(),
          'deltaPrompt': S.string(),
        },
        required: <String>['id', 'label', 'deltaPrompt'],
      ),
    ),
  },
  required: <String>[
    'title',
    'summary',
    'heroTone',
    'meals',
    'shoppingShortfall',
    'quickActions',
  ],
);
