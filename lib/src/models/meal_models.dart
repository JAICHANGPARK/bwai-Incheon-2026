class MealRequest {
  const MealRequest({
    required this.ingredients,
    required this.mood,
    required this.timeBudget,
    required this.servings,
    required this.dietaryMode,
  });

  factory MealRequest.initial() {
    return const MealRequest(
      ingredients: '계란, 양파, 김치, 밥',
      mood: '든든하고 한국적인 집밥',
      timeBudget: 20,
      servings: 2,
      dietaryMode: 'omnivore',
    );
  }

  final String ingredients;
  final String mood;
  final int timeBudget;
  final int servings;
  final String dietaryMode;

  MealRequest copyWith({
    String? ingredients,
    String? mood,
    int? timeBudget,
    int? servings,
    String? dietaryMode,
  }) {
    return MealRequest(
      ingredients: ingredients ?? this.ingredients,
      mood: mood ?? this.mood,
      timeBudget: timeBudget ?? this.timeBudget,
      servings: servings ?? this.servings,
      dietaryMode: dietaryMode ?? this.dietaryMode,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'ingredients': ingredients,
      'mood': mood,
      'timeBudget': timeBudget,
      'servings': servings,
      'dietaryMode': dietaryMode,
    };
  }
}

class QuickAction {
  const QuickAction({
    required this.id,
    required this.label,
    required this.deltaPrompt,
  });

  final String id;
  final String label;
  final String deltaPrompt;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'label': label,
      'deltaPrompt': deltaPrompt,
    };
  }

  factory QuickAction.fromJson(Map<String, Object?> json) {
    return QuickAction(
      id: json['id']! as String,
      label: json['label']! as String,
      deltaPrompt: json['deltaPrompt']! as String,
    );
  }
}

class ShoppingItem {
  const ShoppingItem({required this.name, required this.reason});

  final String name;
  final String reason;

  Map<String, Object?> toJson() {
    return <String, Object?>{'name': name, 'reason': reason};
  }

  factory ShoppingItem.fromJson(Map<String, Object?> json) {
    return ShoppingItem(
      name: json['name']! as String,
      reason: json['reason']! as String,
    );
  }
}

class MealOption {
  const MealOption({
    required this.id,
    required this.name,
    required this.cuisine,
    required this.cookMinutes,
    required this.difficulty,
    required this.ingredientsUsed,
    required this.missingIngredients,
    required this.stepsPreview,
    required this.whyThisFits,
  });

  final String id;
  final String name;
  final String cuisine;
  final int cookMinutes;
  final String difficulty;
  final List<String> ingredientsUsed;
  final List<String> missingIngredients;
  final List<String> stepsPreview;
  final String whyThisFits;

  MealOption copyWith({
    String? id,
    String? name,
    String? cuisine,
    int? cookMinutes,
    String? difficulty,
    List<String>? ingredientsUsed,
    List<String>? missingIngredients,
    List<String>? stepsPreview,
    String? whyThisFits,
  }) {
    return MealOption(
      id: id ?? this.id,
      name: name ?? this.name,
      cuisine: cuisine ?? this.cuisine,
      cookMinutes: cookMinutes ?? this.cookMinutes,
      difficulty: difficulty ?? this.difficulty,
      ingredientsUsed: ingredientsUsed ?? this.ingredientsUsed,
      missingIngredients: missingIngredients ?? this.missingIngredients,
      stepsPreview: stepsPreview ?? this.stepsPreview,
      whyThisFits: whyThisFits ?? this.whyThisFits,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'cuisine': cuisine,
      'cookMinutes': cookMinutes,
      'difficulty': difficulty,
      'ingredientsUsed': ingredientsUsed,
      'missingIngredients': missingIngredients,
      'stepsPreview': stepsPreview,
      'whyThisFits': whyThisFits,
    };
  }

  factory MealOption.fromJson(Map<String, Object?> json) {
    return MealOption(
      id: json['id']! as String,
      name: json['name']! as String,
      cuisine: json['cuisine']! as String,
      cookMinutes: (json['cookMinutes']! as num).toInt(),
      difficulty: json['difficulty']! as String,
      ingredientsUsed: (json['ingredientsUsed']! as List<Object?>)
          .cast<String>(),
      missingIngredients: (json['missingIngredients']! as List<Object?>)
          .cast<String>(),
      stepsPreview: (json['stepsPreview']! as List<Object?>).cast<String>(),
      whyThisFits: json['whyThisFits']! as String,
    );
  }
}

class MealPlan {
  const MealPlan({
    required this.title,
    required this.summary,
    required this.heroTone,
    required this.meals,
    required this.shoppingShortfall,
    required this.quickActions,
  });

  final String title;
  final String summary;
  final String heroTone;
  final List<MealOption> meals;
  final List<ShoppingItem> shoppingShortfall;
  final List<QuickAction> quickActions;

  MealPlan copyWith({
    String? title,
    String? summary,
    String? heroTone,
    List<MealOption>? meals,
    List<ShoppingItem>? shoppingShortfall,
    List<QuickAction>? quickActions,
  }) {
    return MealPlan(
      title: title ?? this.title,
      summary: summary ?? this.summary,
      heroTone: heroTone ?? this.heroTone,
      meals: meals ?? this.meals,
      shoppingShortfall: shoppingShortfall ?? this.shoppingShortfall,
      quickActions: quickActions ?? this.quickActions,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'title': title,
      'summary': summary,
      'heroTone': heroTone,
      'meals': meals.map((meal) => meal.toJson()).toList(),
      'shoppingShortfall': shoppingShortfall
          .map((item) => item.toJson())
          .toList(),
      'quickActions': quickActions.map((item) => item.toJson()).toList(),
    };
  }

  factory MealPlan.fromJson(Map<String, Object?> json) {
    return MealPlan(
      title: json['title']! as String,
      summary: json['summary']! as String,
      heroTone: json['heroTone']! as String,
      meals: (json['meals']! as List<Object?>)
          .cast<Map<Object?, Object?>>()
          .map(
            (entry) => MealOption.fromJson(
              entry.map((key, value) => MapEntry('$key', value)),
            ),
          )
          .toList(),
      shoppingShortfall: (json['shoppingShortfall']! as List<Object?>)
          .cast<Map<Object?, Object?>>()
          .map(
            (entry) => ShoppingItem.fromJson(
              entry.map((key, value) => MapEntry('$key', value)),
            ),
          )
          .toList(),
      quickActions: (json['quickActions']! as List<Object?>)
          .cast<Map<Object?, Object?>>()
          .map(
            (entry) => QuickAction.fromJson(
              entry.map((key, value) => MapEntry('$key', value)),
            ),
          )
          .toList(),
    );
  }
}

class TraceEntry {
  const TraceEntry({
    required this.phase,
    required this.message,
    required this.details,
  });

  final String phase;
  final String message;
  final String details;
}
