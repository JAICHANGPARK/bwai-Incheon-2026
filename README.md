# Fridge Meal Planner Codelab

`final` 브랜치입니다. `GenUI + flutter_adk + Gemini API key` 기반의 완성본이며, refine action과 meal selection이 모두 planner rerun으로 연결됩니다.

## Demo Scenario

- 입력: `계란, 양파, 김치로 20분 안에 저녁`
- 동작: 입력 -> ADK tool call -> structured `MealPlan` 생성 -> GenUI meal board 렌더 -> refine 또는 meal selection -> rerun
- 1급 타깃: Android, macOS
- 보너스 타깃: Web

## Run

```bash
flutter run -d macos --dart-define=GEMINI_API_KEY=YOUR_KEY
```

```bash
flutter run -d android --dart-define=GEMINI_API_KEY=YOUR_KEY
```

API key가 없으면 manual fallback board가 같은 action loop를 대신 보여줍니다.

## Branches

```bash
git switch starter
git switch checkpoint-1-shell
git switch checkpoint-2-genui
git switch checkpoint-3-adk
git switch checkpoint-4-events
git switch final
```

`starter` 브랜치의 README가 참가자용 메인 가이드입니다.

## Included

- `lib/src/genui/`: GenUI catalog, custom components, fixed surface prompt
- `lib/src/logic/meal_planner_agent.dart`: `flutter_adk` runner, local tools, schema validation
- `lib/src/logic/meal_planner_controller.dart`: request state, GenUI data model, action rerun loop
- `assets/data/recipes_seed.json`, `assets/data/pantry_aliases.json`: 로컬 seed/tool source
- `tool/agent_preview.dart`: 발표자용 `adk_dart` CLI preview

## Presenter Preview

```bash
dart run tool/agent_preview.dart --ingredients "계란, 양파, 김치, 밥" --mood "든든하고 매콤한 집밥" --time 20 --servings 2 --diet omnivore
```

이 스크립트는 Flutter 앱 없이 `adk_dart`로 `findMealCandidates -> suggestSubstitutions -> summary` 흐름을 보여줍니다.

## Verification

```bash
flutter analyze
flutter test
flutter build web --dart-define=GEMINI_API_KEY=YOUR_KEY
```

Web은 완성본 기준 보너스 경로입니다.
