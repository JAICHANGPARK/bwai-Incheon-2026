import 'package:genui/genui.dart';

class MealActionMessageProcessor extends A2uiMessageProcessor {
  MealActionMessageProcessor({
    required super.catalogs,
    required this.onUserAction,
  });

  final void Function(UserActionEvent event) onUserAction;

  @override
  void handleUiEvent(UiEvent event) {
    if (event is UserActionEvent) {
      onUserAction(event);
      return;
    }
    super.handleUiEvent(event);
  }
}
