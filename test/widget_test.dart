import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fridge_meal_planner/src/app.dart';

void main() {
  testWidgets('missing API key state is visible on startup', (tester) async {
    await tester.pumpWidget(const FridgeMealPlannerApp());
    await tester.pumpAndSettle();

    expect(find.text('Fridge Meal Planner'), findsOneWidget);
    expect(find.text('Tonight\'s Fridge Brief'), findsOneWidget);
    expect(find.text('Run Planner'), findsOneWidget);
    expect(find.text('더 빨리'), findsOneWidget);
    expect(find.textContaining('GEMINI_API_KEY가 없어서'), findsOneWidget);
  });

  testWidgets('manual fallback quick action reruns planner', (tester) async {
    await tester.pumpWidget(const FridgeMealPlannerApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('더 빨리'));
    await tester.tap(find.text('더 빨리'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('10분 컷'));
    expect(find.text('10분 컷'), findsOneWidget);
    expect(
      find.textContaining('local fallback plan으로 액션을 반영했습니다.'),
      findsOneWidget,
    );
  });

  testWidgets('manual fallback meal selection promotes the picked option', (
    tester,
  ) async {
    await tester.pumpWidget(const FridgeMealPlannerApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('양파 달걀 덮밥'));
    await tester.tap(find.widgetWithText(FilledButton, 'Pick this').at(1));
    await tester.pumpAndSettle();

    expect(find.text('양파 달걀 덮밥 중심 추천'), findsOneWidget);
    expect(
      find.textContaining('local fallback plan으로 액션을 반영했습니다.'),
      findsOneWidget,
    );
  });
}
