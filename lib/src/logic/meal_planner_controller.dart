import 'package:flutter/foundation.dart';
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
      repository: RecipeRepository(),
      onTrace: _appendTrace,
    );
  }

  final EnvConfig env;

  MealRequest _request;
  MealPlan _plan;
  bool _isLoading = false;
  bool _isInitializingGenUi = false;
  String? _statusMessage =
      'checkpoint-3-adk: local preview 대신 flutter_adk agent가 plan을 생성합니다.';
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
            'GEMINI_API_KEY가 없어서 현재는 sample plan fallback으로 동작합니다. checkpoint-3을 체험하려면 --dart-define=GEMINI_API_KEY=... 로 실행하세요.';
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
        onUserAction: _handlePendingUserAction,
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
          'GenUI surface 요청을 보냈습니다. 이제 버튼을 누르면 ADK runner가 meal plan을 생성합니다.';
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

  Future<void> planMeals() async {
    if (!env.hasApiKey) {
      _plan = buildShellPreviewPlan(_request);
      _syncDataModel();
      _statusMessage =
          'API key가 없어 sample fallback plan을 갱신했습니다. 실제 ADK flow는 key 설정 후 실행됩니다.';
      notifyListeners();
      return;
    }

    _traceEntries.clear();
    _isLoading = true;
    _statusMessage = 'flutter_adk runner가 냉장고 재료를 분석하는 중입니다.';
    notifyListeners();

    try {
      _plan = await _agentService.planMeals(_request);
      _syncDataModel();
      _statusMessage = canRenderGenUi
          ? 'ADK가 만든 plan을 GenUI surface에 반영했습니다.'
          : 'ADK plan을 생성했고 manual fallback으로 표시합니다.';
      _appendTrace(
        const TraceEntry(
          phase: 'next',
          message: 'Event wiring is still pending.',
          details:
              '다음 브랜치에서 apply_refine/select_meal 이벤트를 실제 ADK rerun으로 연결합니다.',
        ),
      );
    } catch (error) {
      _plan = buildShellPreviewPlan(_request);
      _syncDataModel();
      _statusMessage = 'ADK 실행에 실패해서 sample fallback plan으로 되돌렸습니다.';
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

  void _handlePendingUserAction(UserActionEvent event) {
    _appendTrace(
      TraceEntry(
        phase: 'event-pending',
        message: 'Captured ${event.name}.',
        details: 'event wiring은 checkpoint-4에서 연결합니다. context=${event.context}',
      ),
    );
    _statusMessage =
        '사용자 액션은 캡처됐지만 아직 처리되지는 않습니다. checkpoint-4에서 ADK rerun에 연결합니다.';
    notifyListeners();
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
