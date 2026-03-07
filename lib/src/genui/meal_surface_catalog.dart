import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import 'meal_surface_prompt.dart';

Catalog buildMealCatalog() {
  return CoreCatalogItems.asCatalog().copyWith(<CatalogItem>[
    _mealCard,
    _refineActionBar,
  ], catalogId: mealCatalogId);
}

final CatalogItem _mealCard = CatalogItem(
  name: 'MealCard',
  dataSchema: S.object(
    properties: {
      'basePath': S.string(
        description:
            'Absolute path in the data model to a meal object such as /plan/meals/meal_0.',
      ),
    },
    required: ['basePath'],
  ),
  exampleData: <ExampleBuilderCallback>[
    () => '''
      [
        {
          "id": "root",
          "component": {
            "MealCard": {
              "basePath": "/plan/meals/meal_0"
            }
          }
        }
      ]
    ''',
  ],
  widgetBuilder: (itemContext) {
    final data = itemContext.data as JsonMap;
    final basePath = data['basePath'] as String;
    final notifier = itemContext.dataContext.subscribe<Map<String, Object?>>(
      DataPath(basePath),
    );

    return ValueListenableBuilder<Map<String, Object?>?>(
      valueListenable: notifier,
      builder: (context, meal, _) {
        if (meal == null || meal.isEmpty) {
          return const SizedBox.shrink();
        }

        final ingredientsUsed =
            (meal['ingredientsUsed'] as List<Object?>? ?? const [])
                .cast<String>();
        final missing =
            (meal['missingIngredients'] as List<Object?>? ?? const [])
                .cast<String>();

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        meal['name'] as String? ?? '',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${meal['cookMinutes'] ?? '--'} min',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${meal['cuisine'] ?? ''} • ${meal['difficulty'] ?? ''}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF7C6556),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  meal['whyThisFits'] as String? ?? '',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ingredientsUsed
                      .map((ingredient) => Chip(label: Text(ingredient)))
                      .toList(),
                ),
                if (missing.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    '추가로 있으면 좋은 것: ${missing.join(', ')}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonal(
                    onPressed: () {
                      itemContext.dispatchEvent(
                        UserActionEvent(
                          name: 'select_meal',
                          sourceComponentId: itemContext.id,
                          context: <String, Object?>{
                            'mealId': meal['id'] as String? ?? '',
                          },
                        ),
                      );
                    },
                    child: const Text('Pick this'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  },
);

final CatalogItem _refineActionBar = CatalogItem(
  name: 'RefineActionBar',
  dataSchema: S.object(
    properties: {
      'dataPath': S.string(
        description:
            'Absolute path in the data model to a quick action map such as /plan/quickActions.',
      ),
    },
    required: ['dataPath'],
  ),
  exampleData: <ExampleBuilderCallback>[
    () => '''
      [
        {
          "id": "root",
          "component": {
            "RefineActionBar": {
              "dataPath": "/plan/quickActions"
            }
          }
        }
      ]
    ''',
  ],
  widgetBuilder: (itemContext) {
    final data = itemContext.data as JsonMap;
    final dataPath = data['dataPath'] as String;
    final notifier = itemContext.dataContext.subscribe<Map<String, Object?>>(
      DataPath(dataPath),
    );

    return ValueListenableBuilder<Map<String, Object?>?>(
      valueListenable: notifier,
      builder: (context, actions, _) {
        if (actions == null || actions.isEmpty) {
          return const SizedBox.shrink();
        }

        final entries = actions.entries.toList();
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: entries.map((entry) {
            final action = entry.value as Map<String, Object?>;
            return ActionChip(
              label: Text(action['label'] as String? ?? entry.key),
              onPressed: () {
                itemContext.dispatchEvent(
                  UserActionEvent(
                    name: 'apply_refine',
                    sourceComponentId: itemContext.id,
                    context: <String, Object?>{
                      'actionId': action['id'] as String? ?? entry.key,
                      'deltaPrompt': action['deltaPrompt'] as String? ?? '',
                    },
                  ),
                );
              },
            );
          }).toList(),
        );
      },
    );
  },
);
