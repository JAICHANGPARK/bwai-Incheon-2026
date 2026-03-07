# Fridge Meal Planner Codelab

`checkpoint-3-adk` 브랜치입니다. plan 생성이 이제 `flutter_adk` runner + local function tools로 바뀌었습니다.

## Run

```bash
flutter run -d macos --dart-define=GEMINI_API_KEY=YOUR_KEY
```

API key가 없으면 sample fallback plan으로 동작합니다.

## This Branch

- `MealPlannerAgentService`가 `Agent`, `Gemini`, `FunctionTool`, `InMemoryRunner`를 사용합니다.
- `findMealCandidates(...)`와 `suggestSubstitutions(...)`가 local recipe seed를 읽습니다.
- ADK 출력은 `mealPlan` structured state로 저장되고, 앱은 이를 `MealPlan`으로 파싱해 GenUI에 전달합니다.
- surface action은 아직 캡처만 합니다. 실제 rerun 연결은 다음 브랜치에서 합니다.

## Next

```bash
git switch checkpoint-4-events
```

다음 브랜치에서 `apply_refine`와 `select_meal`을 실제 request 수정 + ADK rerun으로 연결합니다.
