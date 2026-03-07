# Fridge Meal Planner Codelab

`checkpoint-1-shell` 브랜치입니다. 입력 shell과 polished sample preview는 완성되어 있고, 결과 패널은 아직 manual board입니다.

## Goal

- 1시간 안에 `GenUI + flutter_adk + Gemini API key` 기반의 `Fridge Meal Planner`를 완성합니다.
- 사용자는 냉장고 재료, 시간, 기분을 입력하고 앱은 오늘 저녁 후보 3개를 제안합니다.
- 최종 구조는 `GenUI가 화면을 만들고`, `ADK가 meal decision을 담당하는` 형태입니다.

## Run

```bash
flutter run -d macos --dart-define=GEMINI_API_KEY=YOUR_KEY
```

Android나 Chrome Web으로도 실행할 수 있습니다.

## Branches

```bash
git switch checkpoint-2-genui
git switch checkpoint-3-adk
git switch checkpoint-4-events
git switch final
```

## This Branch

- 반응형 입력 폼과 결과 패널이 준비되어 있습니다.
- `Build Shell Preview`를 누르면 입력값을 기준으로 로컬 heuristic plan이 다시 그려집니다.
- API key 주입 구조는 이미 잡혀 있고, 다음 브랜치에서 같은 패널을 GenUI surface로 대체합니다.

## TODO Map

- [lib/src/ui/home_page.dart](lib/src/ui/home_page.dart): 다음 단계에서 manual result panel을 GenUI surface로 바꿉니다.
- [lib/src/logic/meal_planner_controller.dart](lib/src/logic/meal_planner_controller.dart): 현재는 local preview만 만들고, 이후 ADK runner와 실제 request cycle을 넣습니다.
- `checkpoint-2-genui`에서 `lib/src/genui/` 아래에 catalog, custom widgets, surface wiring을 추가합니다.
- `checkpoint-3-adk`에서 `assets/data/recipes_seed.json`과 `assets/data/pantry_aliases.json`을 실제 tool source로 연결합니다.
