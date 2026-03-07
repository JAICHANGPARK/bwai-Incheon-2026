import 'dart:convert';

typedef RecipeStringLoader = Future<String> Function(String assetPath);

class RecipeRepository {
  RecipeRepository({required RecipeStringLoader loadString})
    : _loadString = loadString;

  final RecipeStringLoader _loadString;

  List<Map<String, Object?>>? _recipes;
  Map<String, String>? _aliases;

  Future<List<Map<String, Object?>>> loadRecipes() async {
    if (_recipes != null) {
      return _recipes!;
    }

    final raw =
        jsonDecode(await _loadString('assets/data/recipes_seed.json'))
            as List<Object?>;
    _recipes = raw
        .cast<Map<Object?, Object?>>()
        .map((entry) => entry.map((key, value) => MapEntry('$key', value)))
        .toList();
    return _recipes!;
  }

  Future<Map<String, String>> loadAliases() async {
    if (_aliases != null) {
      return _aliases!;
    }

    final raw =
        jsonDecode(await _loadString('assets/data/pantry_aliases.json'))
            as Map<Object?, Object?>;
    _aliases = raw.map(
      (key, value) => MapEntry('$key'.toLowerCase(), '$value'),
    );
    return _aliases!;
  }

  Future<List<String>> normalizeIngredients(String ingredients) async {
    final aliases = await loadAliases();
    final tokens =
        ingredients
            .split(RegExp(r'[,\n/]'))
            .map((token) => token.trim())
            .where((token) => token.isNotEmpty)
            .map((token) => aliases[token.toLowerCase()] ?? token)
            .toSet()
            .toList()
          ..sort();
    return tokens;
  }
}
