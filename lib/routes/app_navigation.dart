import 'package:material_ui/material_ui.dart';

abstract final class AppNavigation {
  static Future<T?> push<T extends Object?>(
    BuildContext context,
    Widget screen,
  ) {
    // Sem isto, ao voltar o campo recupera o foco e o teclado reabre sozinho.
    FocusManager.instance.primaryFocus?.unfocus();
    return Navigator.of(context)
        .push<T>(MaterialPageRoute<T>(builder: (_) => screen));
  }

  static Future<T?> pushReplacement<T extends Object?>(
    BuildContext context,
    Widget screen,
  ) =>
      Navigator.of(context)
          .pushReplacement<T, void>(MaterialPageRoute<T>(builder: (_) => screen));

  /// Abre [screen] como raiz, descartando toda a pilha anterior.
  ///
  /// Usada quando o estado de acesso muda (cadastro, login, bloqueio): o
  /// "voltar" não pode alcançar telas do estado anterior.
  static Future<T?> resetTo<T extends Object?>(
    BuildContext context,
    Widget screen,
  ) =>
      Navigator.of(context).pushAndRemoveUntil<T>(
        MaterialPageRoute<T>(builder: (_) => screen),
        (_) => false,
      );

  static void pop(BuildContext context, [Object? result]) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(result);
    }
  }
}
