import 'package:material_ui/material_ui.dart';

abstract final class AppNavigation {
  static Future<T?> push<T extends Object?>(
    BuildContext context,
    Widget screen,
  ) =>
      Navigator.of(context)
          .push<T>(MaterialPageRoute<T>(builder: (_) => screen));

  static Future<T?> pushReplacement<T extends Object?>(
    BuildContext context,
    Widget screen,
  ) =>
      Navigator.of(context)
          .pushReplacement<T, void>(MaterialPageRoute<T>(builder: (_) => screen));

  static void pop(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }
  }
}
