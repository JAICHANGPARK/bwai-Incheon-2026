import 'package:flutter/foundation.dart';

import '../config/env.dart';
import '../data/sample_meal_plan.dart';
import '../models/meal_models.dart';

class MealPlannerController extends ChangeNotifier {
  MealPlannerController({required this.env})
    : _request = MealRequest.initial(),
      _plan = sampleMealPlan,
      _traceEntries = const <TraceEntry>[
        TraceEntry(
          phase: 'starter',
          message: 'Starter scaffold is active.',
          details:
              'Checkpoint 브랜치를 따라가며 shell, GenUI, ADK, event wiring을 채웁니다.',
        ),
      ];

  final EnvConfig env;

  MealRequest _request;
  // ignore: prefer_final_fields
  MealPlan _plan;
  bool _isLoading = false;
  String? _statusMessage =
      'TODO: checkpoint-2에서 GenUI surface를 만들고 checkpoint-3에서 ADK를 연결합니다.';
  final List<TraceEntry> _traceEntries;

  MealRequest get request => _request;
  MealPlan get plan => _plan;
  bool get isLoading => _isLoading;
  String? get statusMessage => _statusMessage;
  List<TraceEntry> get traceEntries =>
      List<TraceEntry>.unmodifiable(_traceEntries);

  void updateIngredients(String value) {
    _request = _request.copyWith(ingredients: value);
    notifyListeners();
  }

  void updateMood(String value) {
    _request = _request.copyWith(mood: value);
    notifyListeners();
  }

  void updateTimeBudget(int value) {
    _request = _request.copyWith(timeBudget: value);
    notifyListeners();
  }

  void updateServings(int value) {
    _request = _request.copyWith(servings: value);
    notifyListeners();
  }

  void updateDietaryMode(String value) {
    _request = _request.copyWith(dietaryMode: value);
    notifyListeners();
  }

  Future<void> planMeals() async {
    _isLoading = true;
    _statusMessage =
        'TODO(codelab): checkpoint-3-adk에서 로컬 recipe seed + flutter_adk agent 실행으로 교체합니다.';
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 300));

    _isLoading = false;
    notifyListeners();
  }
}
