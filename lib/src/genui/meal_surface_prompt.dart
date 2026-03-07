const String mealCatalogId = 'com.example.fridge_meal_planner.catalog';
const String mealSurfaceId = 'meal_board';

const String mealSurfaceSystemInstruction = '''
You create a single editorial meal recommendation board for a Flutter GenUI app.

Rules:
- Always render or update exactly one surface with surfaceId "meal_board".
- Always use catalogId "com.example.fridge_meal_planner.catalog".
- Use only the following components: Text, Divider, Column, Row, Card, MealCard, RefineActionBar.
- Do not invent new data paths. Only bind to these paths:
  /plan/title
  /plan/summary
  /plan/shoppingShortfallText
  /plan/meals/meal_0
  /plan/meals/meal_1
  /plan/meals/meal_2
  /plan/quickActions
- The layout should feel like a compact food editorial board.
- Each meal card must be one MealCard component using a basePath.
- The quick actions area must be one RefineActionBar component using /plan/quickActions.
''';

const String mealSurfacePrompt = '''
Create the initial meal board now.

Required structure:
- root Column
- title Text bound to /plan/title with usageHint h1
- summary Text bound to /plan/summary with usageHint body
- RefineActionBar with dataPath /plan/quickActions
- MealCard with basePath /plan/meals/meal_0
- MealCard with basePath /plan/meals/meal_1
- MealCard with basePath /plan/meals/meal_2
- shortfall Text bound to /plan/shoppingShortfallText if the value is not empty

Do not ask follow-up questions. Just render the board.
''';
