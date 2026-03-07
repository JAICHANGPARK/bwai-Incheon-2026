import 'package:flutter_test/flutter_test.dart';

import 'package:fridge_meal_planner/src/app.dart';

void main() {
  testWidgets('checkpoint genui renders hero copy', (tester) async {
    await tester.pumpWidget(const FridgeMealPlannerApp());
    await tester.pumpAndSettle();

    expect(find.text('Fridge Meal Planner'), findsOneWidget);
    expect(find.text('GenUI stage is ready to initialize.'), findsOneWidget);
  });
}
