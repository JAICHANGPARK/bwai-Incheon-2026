import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:genui/genui.dart';
import 'package:genui_google_generative_ai/genui_google_generative_ai.dart';

import '../config/env.dart';
import '../data/recipe_repository.dart';
import '../data/sample_meal_plan.dart';
import '../genui/meal_message_processor.dart';
import '../genui/meal_surface_catalog.dart';
import '../genui/meal_surface_prompt.dart';
import '../models/meal_models.dart';
import 'meal_planner_agent.dart';

class MealPlannerController extends ChangeNotifier {
  MealPlannerController({required this.env})
    : _request = MealRequest.initial(),
      _plan = sampleMealPlan,
      _traceEntries = <TraceEntry>[
        const TraceEntry(
          phase: 'adk',
          message: 'ADK stage is ready to initialize.',
          details:
              'API key가 있으면 flutter_adk runner가 local tools를 사용해 plan을 생성합니다.',
        ),
      ] {
    _agentService = MealPlannerAgentService(
      env: env,
      repository: RecipeRepository(loadString: rootBundle.loadString),
      onTrace: _appendTrace,
    );
  }

  final EnvConfig env;

  MealRequest _request;
  MealPlan _plan;
  bool _isLoading = false;
  bool _isInitializingGenUi = false;
  String? _statusMessage =
      'final: surface action과 manual fallback action이 모두 ADK rerun으로 연결됩니다.';
  String? _genUiError;
  final List<TraceEntry> _traceEntries;
  final List<String> _surfaceIds = <String>[];

  MealActionMessageProcessor? _messageProcessor;
  GenUiConversation? _conversation;
  late final MealPlannerAgentService _agentService;

  MealRequest get request => _request;
  MealPlan get plan => _plan;
  bool get isLoading => _isLoading;
  bool get isInitializingGenUi => _isInitializingGenUi;
  String? get statusMessage => _statusMessage;
  String? get genUiError => _genUiError;
  List<TraceEntry> get traceEntries =>
      List<TraceEntry>.unmodifiable(_traceEntries);
  String? get activeSurfaceId => _surfaceIds.isEmpty ? null : _surfaceIds.first;
  GenUiHost? get genUiHost => _conversation?.host;
  bool get canRenderGenUi => genUiHost != null && activeSurfaceId != null;

  Future<void> initialize() async {
    if (!env.hasApiKey || _conversation != null || _isInitializingGenUi) {
      if (!env.hasApiKey) {
        _statusMessage =
            'GEMINI_API_KEY가 없어서 현재는 sample fallback plan으로 동작합니다. checkpoint-4의 action rerun은 manual board에서도 체험할 수 있습니다.';
        notifyListeners();
      }
      return;
    }

    _isInitializingGenUi = true;
    _statusMessage = 'GenUI surface를 초기화하는 중입니다.';
    notifyListeners();

    try {
      final catalog = buildMealCatalog();
      final processor = MealActionMessageProcessor(
        catalogs: <Catalog>[catalog],
        onUserAction: (event) {
          unawaited(_handleUserAction(event));
        },
      );
      final generator = GoogleGenerativeAiContentGenerator(
        catalog: catalog,
        systemInstruction: mealSurfaceSystemInstruction,
        modelName: env.modelName,
        apiKey: env.geminiApiKey,
      );
      final conversation = GenUiConversation(
        contentGenerator: generator,
        a2uiMessageProcessor: processor,
        onSurfaceAdded: _onSurfaceAdded,
        onSurfaceDeleted: _onSurfaceDeleted,
        onError: (error) {
          _genUiError = '${error.error}';
          _appendTrace(
            TraceEntry(
              phase: 'genui-error',
              message: 'Surface generation failed.',
              details: _genUiError!,
            ),
          );
          _statusMessage = 'GenUI surface 생성에 실패해서 manual fallback을 유지합니다.';
          notifyListeners();
        },
      );

      _messageProcessor = processor;
      _conversation = conversation;
      _syncDataModel();
      await _conversation!.sendRequest(UserMessage.text(mealSurfacePrompt));
      _appendTrace(
        TraceEntry(
          phase: 'genui',
          message: 'Surface request sent.',
          details: 'model=${env.modelName}, surfaceId=$mealSurfaceId',
        ),
      );
      _statusMessage =
          'GenUI surface 요청을 보냈습니다. 이제 quick action과 meal selection이 모두 ADK rerun으로 이어집니다.';
    } catch (error) {
      _genUiError = '$error';
      _statusMessage = 'GenUI 초기화에 실패했습니다. manual fallback을 유지합니다.';
      _appendTrace(
        TraceEntry(
          phase: 'genui-error',
          message: 'Initialization failed.',
          details: _genUiError!,
        ),
      );
    } finally {
      _isInitializingGenUi = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _conversation?.dispose();
    super.dispose();
  }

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

  void applyQuickAction(QuickAction action) {
    if (_isLoading) {
      return;
    }
    unawaited(
      _handleUserAction(
        UserActionEvent(
          name: 'apply_refine',
          sourceComponentId: 'manual_board',
          context: <String, Object?>{
            'actionId': action.id,
            'deltaPrompt': action.deltaPrompt,
          },
        ),
      ),
    );
  }

  void selectMeal(String mealId) {
    if (_isLoading) {
      return;
    }
    unawaited(
      _handleUserAction(
        UserActionEvent(
          name: 'select_meal',
          sourceComponentId: 'manual_board',
          context: <String, Object?>{'mealId': mealId},
        ),
      ),
    );
  }

  Future<void> planMeals() async {
    await _runPlanner(
      sourcePhase: 'manual',
      message: 'Planner run requested.',
      details:
          'ingredients="${_request.ingredients}", mood="${_request.mood}", time=${_request.timeBudget}',
    );
  }

  Future<void> _handleUserAction(UserActionEvent event) async {
    final context = event.context;
    switch (event.name) {
      case 'apply_refine':
        final actionId = context['actionId'] as String? ?? 'refine';
        final deltaPrompt = context['deltaPrompt'] as String? ?? '';
        _request = _requestForRefine(actionId, deltaPrompt);
        notifyListeners();
        await _runPlanner(
          deltaPrompt: deltaPrompt,
          sourcePhase: 'event',
          message: 'Applying refine: $actionId',
          details: 'source=${event.sourceComponentId}, delta="$deltaPrompt"',
        );
      case 'select_meal':
        final mealId = context['mealId'] as String? ?? '';
        final selectedMeal = _mealById(mealId);
        if (selectedMeal == null) {
          _appendTrace(
            TraceEntry(
              phase: 'event-error',
              message: 'Unknown meal selection ignored.',
              details: 'mealId=$mealId',
            ),
          );
          _statusMessage = '선택한 메뉴를 찾지 못해서 기존 plan을 유지합니다.';
          notifyListeners();
          return;
        }
        _request = _requestForSelectedMeal(selectedMeal);
        notifyListeners();
        await _runPlanner(
          deltaPrompt:
              'Make "${selectedMeal.name}" the lead recommendation and keep the other options close in vibe and pantry usage.',
          selectedMealId: selectedMeal.id,
          sourcePhase: 'event',
          message: 'Selecting meal: ${selectedMeal.name}',
          details:
              'source=${event.sourceComponentId}, mealId=${selectedMeal.id}',
        );
      default:
        _appendTrace(
          TraceEntry(
            phase: 'event-ignored',
            message: 'Ignored unsupported action ${event.name}.',
            details: '$context',
          ),
        );
        _statusMessage = '지원하지 않는 액션이라 기존 plan을 유지합니다.';
        notifyListeners();
    }
  }

  Future<void> _runPlanner({
    String? deltaPrompt,
    String? selectedMealId,
    required String sourcePhase,
    required String message,
    required String details,
  }) async {
    _traceEntries
      ..clear()
      ..add(TraceEntry(phase: sourcePhase, message: message, details: details));

    if (!env.hasApiKey) {
      _plan = _buildFallbackPlan(
        deltaPrompt: deltaPrompt,
        selectedMealId: selectedMealId,
      );
      _syncDataModel();
      _statusMessage = deltaPrompt == null && selectedMealId == null
          ? 'API key가 없어 sample fallback plan을 갱신했습니다. 실제 ADK flow는 key 설정 후 실행됩니다.'
          : 'API key가 없어 local fallback plan으로 액션을 반영했습니다.';
      _appendTrace(
        TraceEntry(
          phase: 'fallback',
          message: 'Local fallback updated.',
          details:
              'selectedMealId=$selectedMealId, delta=${deltaPrompt ?? '-'}',
        ),
      );
      notifyListeners();
      return;
    }

    _isLoading = true;
    _statusMessage = deltaPrompt == null && selectedMealId == null
        ? 'flutter_adk runner가 냉장고 재료를 분석하는 중입니다.'
        : 'surface action을 반영해서 flutter_adk runner를 다시 실행하는 중입니다.';
    notifyListeners();

    try {
      final generatedPlan = await _agentService.planMeals(
        _request,
        deltaPrompt: deltaPrompt,
      );
      _plan = _promoteMeal(generatedPlan, selectedMealId);
      _syncDataModel();
      _statusMessage = canRenderGenUi
          ? 'ADK rerun 결과를 GenUI surface에 반영했습니다.'
          : 'ADK rerun 결과를 manual fallback board로 표시합니다.';
      _appendTrace(
        TraceEntry(
          phase: 'event-applied',
          message: 'Action applied to planner state.',
          details:
              'selectedMealId=$selectedMealId, delta=${deltaPrompt ?? 'base-request'}',
        ),
      );
    } catch (error) {
      _plan = _buildFallbackPlan(
        deltaPrompt: deltaPrompt,
        selectedMealId: selectedMealId,
      );
      _syncDataModel();
      _statusMessage = 'ADK 실행에 실패해서 local fallback plan으로 전환했습니다.';
      _appendTrace(
        TraceEntry(
          phase: 'adk-error',
          message: 'Runner failed.',
          details: '$error',
        ),
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  MealRequest _requestForRefine(String actionId, String deltaPrompt) {
    var updated = _request;

    if (actionId.contains('faster') || deltaPrompt.contains('빠른')) {
      final nextBudget = (_request.timeBudget - 5).clamp(10, 40);
      updated = updated.copyWith(timeBudget: nextBudget.toInt());
    }
    if (actionId.contains('hearty') || deltaPrompt.contains('든든')) {
      updated = updated.copyWith(mood: _appendMoodHint(updated.mood, '더 든든하게'));
    }
    if (actionId.contains('spicy') || deltaPrompt.contains('매콤')) {
      updated = updated.copyWith(
        mood: _appendMoodHint(updated.mood, '조금 더 매콤하게'),
      );
    }
    if (actionId.contains('no-shopping') || deltaPrompt.contains('추가')) {
      updated = updated.copyWith(
        mood: _appendMoodHint(updated.mood, '추가 구매 없이'),
      );
    }

    return updated;
  }

  MealRequest _requestForSelectedMeal(MealOption meal) {
    return _request.copyWith(
      mood: _appendMoodHint(_request.mood, '${meal.name} 중심'),
    );
  }

  String _appendMoodHint(String mood, String hint) {
    if (mood.contains(hint)) {
      return mood;
    }
    return '$mood, $hint';
  }

  MealOption? _mealById(String mealId) {
    for (final meal in _plan.meals) {
      if (meal.id == mealId) {
        return meal;
      }
    }
    return null;
  }

  MealPlan _buildFallbackPlan({String? deltaPrompt, String? selectedMealId}) {
    final promoted = _promoteMeal(
      buildShellPreviewPlan(_request),
      selectedMealId,
    );

    MealOption? selectedMeal;
    for (final meal in promoted.meals) {
      if (meal.id == selectedMealId) {
        selectedMeal = meal;
        break;
      }
    }

    final summarySuffix = switch ((deltaPrompt, selectedMeal)) {
      (final prompt?, _) when prompt.isNotEmpty =>
        '리파인: ${prompt.replaceAll('.', '')}',
      (_, final meal?) => '선택 중심: ${meal.name}',
      _ => null,
    };

    if (summarySuffix == null) {
      return promoted;
    }

    return promoted.copyWith(summary: '${promoted.summary} $summarySuffix');
  }

  MealPlan _promoteMeal(MealPlan plan, String? selectedMealId) {
    if (selectedMealId == null) {
      return plan;
    }

    final selectedIndex = plan.meals.indexWhere((meal) {
      return meal.id == selectedMealId;
    });
    if (selectedIndex <= 0) {
      return plan;
    }

    final reorderedMeals = <MealOption>[
      plan.meals[selectedIndex],
      ...plan.meals.take(selectedIndex),
      ...plan.meals.skip(selectedIndex + 1),
    ];
    return plan.copyWith(
      title: '${reorderedMeals.first.name} 중심 추천',
      meals: reorderedMeals,
    );
  }

  void _onSurfaceAdded(SurfaceAdded update) {
    if (!_surfaceIds.contains(update.surfaceId)) {
      _surfaceIds.add(update.surfaceId);
    }
    _syncDataModel(forSurfaceId: update.surfaceId);
    notifyListeners();
  }

  void _onSurfaceDeleted(SurfaceRemoved update) {
    _surfaceIds.remove(update.surfaceId);
    notifyListeners();
  }

  void _syncDataModel({String? forSurfaceId}) {
    final processor = _messageProcessor;
    if (processor == null) {
      return;
    }

    final surfaceId = forSurfaceId ?? activeSurfaceId ?? mealSurfaceId;
    processor
        .dataModelForSurface(surfaceId)
        .update(DataPath.root, _buildDataModelRoot());
  }

  Map<String, Object?> _buildDataModelRoot() {
    final mealEntries = <String, Object?>{};
    for (var index = 0; index < _plan.meals.length; index++) {
      mealEntries['meal_$index'] = _plan.meals[index].toJson();
    }

    final actionEntries = <String, Object?>{};
    for (var index = 0; index < _plan.quickActions.length; index++) {
      actionEntries['action_$index'] = _plan.quickActions[index].toJson();
    }

    final shortfallText = _plan.shoppingShortfall.isEmpty
        ? ''
        : '추가로 있으면 좋은 것: ${_plan.shoppingShortfall.map((item) => item.name).join(', ')}';

    return <String, Object?>{
      'request': _request.toJson(),
      'plan': <String, Object?>{
        'title': _plan.title,
        'summary': _plan.summary,
        'heroTone': _plan.heroTone,
        'shoppingShortfallText': shortfallText,
        'meals': mealEntries,
        'quickActions': actionEntries,
      },
      'loading': _isLoading,
      'error': _genUiError,
    };
  }

  void _appendTrace(TraceEntry entry) {
    _traceEntries.add(entry);
  }
}
