import 'package:flutter/foundation.dart';
import 'package:genui/genui.dart';
import 'package:genui_google_generative_ai/genui_google_generative_ai.dart';

import '../config/env.dart';
import '../data/sample_meal_plan.dart';
import '../genui/meal_message_processor.dart';
import '../genui/meal_surface_catalog.dart';
import '../genui/meal_surface_prompt.dart';
import '../models/meal_models.dart';

class MealPlannerController extends ChangeNotifier {
  MealPlannerController({required this.env})
    : _request = MealRequest.initial(),
      _plan = sampleMealPlan,
      _traceEntries = <TraceEntry>[
        const TraceEntry(
          phase: 'genui',
          message: 'GenUI stage is ready to initialize.',
          details:
              'API key가 있으면 editoral surface를 생성하고, local preview plan을 DataModel에 바인딩합니다.',
        ),
      ];

  final EnvConfig env;

  MealRequest _request;
  MealPlan _plan;
  bool _isLoading = false;
  bool _isInitializingGenUi = false;
  String? _statusMessage =
      'checkpoint-2-genui: manual board를 GenUI surface로 바꾸는 단계입니다.';
  String? _genUiError;
  final List<TraceEntry> _traceEntries;
  final List<String> _surfaceIds = <String>[];

  MealActionMessageProcessor? _messageProcessor;
  GenUiConversation? _conversation;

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
  bool get shouldUseFallbackBoard => !canRenderGenUi;

  Future<void> initialize() async {
    if (!env.hasApiKey || _conversation != null || _isInitializingGenUi) {
      if (!env.hasApiKey) {
        _statusMessage =
            'GEMINI_API_KEY가 없어서 현재는 manual preview로 동작합니다. checkpoint-2를 체험하려면 --dart-define=GEMINI_API_KEY=... 로 실행하세요.';
        notifyListeners();
      }
      return;
    }

    _isInitializingGenUi = true;
    _statusMessage = 'GenUI catalog와 surface를 초기화하는 중입니다.';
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
          _traceEntries.add(
            TraceEntry(
              phase: 'genui-error',
              message: 'Surface generation failed.',
              details: _genUiError!,
            ),
          );
          _statusMessage = 'GenUI surface 생성에 실패해서 manual preview로 유지합니다.';
          notifyListeners();
        },
      );

      _messageProcessor = processor;
      _conversation = conversation;
      _syncDataModel();
      await _conversation!.sendRequest(UserMessage.text(mealSurfacePrompt));
      _traceEntries.add(
        TraceEntry(
          phase: 'genui',
          message: 'Surface request sent.',
          details: 'model=${env.modelName}, surfaceId=$mealSurfaceId',
        ),
      );
      _statusMessage =
          'GenUI surface 요청을 보냈습니다. 다음 브랜치에서 이 데이터 공급자를 ADK runner로 교체합니다.';
    } catch (error) {
      _genUiError = '$error';
      _statusMessage = 'GenUI 초기화에 실패했습니다. manual preview를 유지합니다.';
      _traceEntries.add(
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
    _isLoading = true;
    _statusMessage =
        'Local preview plan을 갱신하고, GenUI surface가 있으면 DataModel도 함께 동기화합니다.';
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 300));

    _plan = buildShellPreviewPlan(_request);
    _syncDataModel();
    _traceEntries
      ..clear()
      ..add(
        TraceEntry(
          phase: 'genui-data',
          message: 'Bound data model refreshed.',
          details:
              'ingredients="${_request.ingredients}", mood="${_request.mood}", time=${_request.timeBudget}, surface=${activeSurfaceId ?? mealSurfaceId}',
        ),
      )
      ..add(
        TraceEntry(
          phase: 'layout',
          message: canRenderGenUi
              ? 'GenUI surface is rendering the current plan.'
              : 'GenUI fallback is active.',
          details: canRenderGenUi
              ? '레이아웃은 Gemini가 생성했고 값만 다시 바인딩했습니다.'
              : 'API key가 없거나 surface 생성 전이라 manual board를 유지합니다.',
        ),
      )
      ..add(
        const TraceEntry(
          phase: 'next',
          message: 'ADK runner still pending.',
          details:
              'checkpoint-3에서 이 local preview plan 생성 로직을 flutter_adk agent + tools로 교체합니다.',
        ),
      );

    _isLoading = false;
    _statusMessage = canRenderGenUi
        ? 'GenUI surface에 새 데이터를 반영했습니다.'
        : 'Manual preview를 갱신했습니다.';
    notifyListeners();
  }

  void _handlePendingUserAction(UserActionEvent event) {
    _traceEntries.add(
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
}
