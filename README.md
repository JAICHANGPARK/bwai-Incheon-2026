# Fridge Meal Planner Codelab

`checkpoint-4-events` 브랜치입니다. refine action과 meal selection이 이제 실제 request 변경 + ADK rerun으로 연결됩니다.

## Run

```bash
flutter run -d macos --dart-define=GEMINI_API_KEY=YOUR_KEY
```

API key가 없으면 manual fallback board가 같은 action loop를 대신 보여줍니다.

## This Branch

- `apply_refine`와 `select_meal` event가 모두 controller의 planner rerun 경로로 연결됩니다.
- quick action은 `MealRequest`를 조정하고, meal selection은 선택한 후보를 중심으로 mood를 보강한 뒤 다시 실행합니다.
- GenUI surface가 없을 때도 manual fallback board가 같은 callback을 사용합니다.
- trace panel에서 event -> ADK/tool -> plan refresh 흐름을 그대로 확인할 수 있습니다.

## Next

```bash
git switch final
```

다음 브랜치에서 테스트, 발표자용 `adk_dart` preview entrypoint, 문서 마감, 플랫폼 검증을 추가합니다.
