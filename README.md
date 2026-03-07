# Fridge Meal Planner Codelab

`starter` 브랜치입니다. 이 브랜치는 실행 가능한 Flutter 골격과 샘플 meal board만 포함합니다.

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
git switch checkpoint-1-shell
git switch checkpoint-2-genui
git switch checkpoint-3-adk
git switch checkpoint-4-events
git switch final
```

## TODO Map

- [lib/src/logic/meal_planner_controller.dart](lib/src/logic/meal_planner_controller.dart): ADK 실행과 상태 갱신을 넣습니다.
- [lib/src/ui/home_page.dart](lib/src/ui/home_page.dart): shell 입력 패널을 다듬고 CTA를 실제 flow로 바꿉니다.
- `checkpoint-2-genui`에서 `lib/src/genui/` 아래에 catalog, custom widgets, surface wiring을 추가합니다.
- `checkpoint-3-adk`에서 `assets/data/recipes_seed.json`과 `assets/data/pantry_aliases.json`을 실제 tool source로 연결합니다.

## Workshop Flow

1. `checkpoint-1-shell`: 반응형 shell과 polished sample preview를 만듭니다.
2. `checkpoint-2-genui`: GenUI surface와 custom catalog를 연결합니다.
3. `checkpoint-3-adk`: `flutter_adk` agent와 local tools를 붙입니다.
4. `checkpoint-4-events`: refine/select event를 ADK rerun으로 연결합니다.
5. `final`: 테스트, 문서, 에러 처리, `adk_dart` preview script를 추가합니다.
