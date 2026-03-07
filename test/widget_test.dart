import 'package:flutter_test/flutter_test.dart';

import 'package:fridge_meal_planner/src/app.dart';

void main() {
  testWidgets('checkpoint 3 renders planner shell', (tester) async {
    await tester.pumpWidget(const FridgeMealPlannerApp());
    await tester.pumpAndSettle();

    expect(find.text('Fridge Meal Planner'), findsOneWidget);
    expect(find.text('Tonight\'s Fridge Brief'), findsOneWidget);
    expect(find.text('Run ADK Planner'), findsOneWidget);
  });
}
