import 'package:flutter/foundation.dart';

import '../config/env.dart';
import '../data/sample_meal_plan.dart';
import '../models/meal_models.dart';

class MealPlannerController extends ChangeNotifier {
  MealPlannerController({required this.env})
    : _request = MealRequest.initial(),
      _plan = sampleMealPlan,
      _traceEntries = <TraceEntry>[
        const TraceEntry(
          phase: 'shell',
          message: 'Responsive shell is ready.',
          details:
              '이 단계에서는 manual preview만 사용하고, 다음 브랜치에서 GenUI surface를 붙입니다.',
        ),
      ];

  final EnvConfig env;

  MealRequest _request;
  MealPlan _plan;
  bool _isLoading = false;
  String? _statusMessage =
      'checkpoint-1-shell: 폼과 preview는 연결됐고, 다음 단계에서 GenUI catalog를 붙입니다.';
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
    _statusMessage = 'Shell preview를 현재 입력 기준으로 다시 구성하는 중입니다.';
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 300));

    _plan = buildShellPreviewPlan(_request);
    _traceEntries
      ..clear()
      ..add(
        TraceEntry(
          phase: 'shell',
          message: 'Local preview rebuilt.',
          details:
              'ingredients="${_request.ingredients}", mood="${_request.mood}", time=${_request.timeBudget}, servings=${_request.servings}',
        ),
      )
      ..add(
        TraceEntry(
          phase: 'api-key',
          message: env.hasApiKey
              ? 'Gemini key detected.'
              : 'Gemini key missing.',
          details: env.hasApiKey
              ? 'checkpoint-2에서 같은 키를 GoogleGenerativeAiContentGenerator에 연결합니다.'
              : '--dart-define=GEMINI_API_KEY=... 로 실행하면 다음 브랜치부터 바로 GenUI surface를 볼 수 있습니다.',
        ),
      )
      ..add(
        const TraceEntry(
          phase: 'next',
          message: 'GenUI and ADK are still pending.',
          details:
              '다음 브랜치에서 manual meal board를 GenUI surface로 치환하고, 그 다음 브랜치에서 flutter_adk runner를 붙입니다.',
        ),
      );

    _isLoading = false;
    _statusMessage =
        'Shell preview가 갱신됐습니다. 다음 브랜치에서 이 결과 패널을 GenUI surface로 바꿉니다.';
    notifyListeners();
  }
}
