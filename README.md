# Fridge Meal Planner Codelab

`checkpoint-2-genui` 브랜치입니다. 결과 패널이 이제 GenUI surface를 우선 사용합니다.

## Run

```bash
flutter run -d macos --dart-define=GEMINI_API_KEY=YOUR_KEY
```

API key가 없으면 manual preview fallback으로 동작합니다.

## This Branch

- `GoogleGenerativeAiContentGenerator`와 `GenUiConversation`이 연결되어 있습니다.
- `MealCard`, `RefineActionBar` custom catalog item이 추가되어 있습니다.
- current plan은 아직 ADK가 아니라 local preview builder가 만들고, 그 값을 `DataModel`로 surface에 밀어 넣습니다.
- surface action은 캡처만 하고 실제 처리하지는 않습니다. 그 연결은 `checkpoint-4-events`에서 합니다.

## Next

```bash
git switch checkpoint-3-adk
```

다음 브랜치에서 `flutter_adk` runner와 local tools를 붙여서 plan 자체를 ADK가 만들게 합니다.
