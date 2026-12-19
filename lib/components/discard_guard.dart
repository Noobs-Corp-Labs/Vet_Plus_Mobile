import 'package:material_ui/material_ui.dart';

/// Pergunta antes de fechar a rota quando há preenchimento não salvo.
///
/// Cobre o botão voltar e o toque fora de uma folha. Um `Navigator.pop`
/// explícito (depois de salvar, ou no botão CANCELAR) não passa por aqui.
class DiscardGuard extends StatefulWidget {
  const DiscardGuard({required this.isDirty, required this.child, super.key});

  static final _mounted = <_DiscardGuardState>{};

  /// Consultado só na hora de sair; não precisa notificar mudanças.
  final bool Function() isDirty;
  final Widget child;

  /// Pergunta antes de uma ação que fecha todas as telas, se alguma delas tiver
  /// preenchimento não salvo. `true` se puder seguir.
  static Future<bool> confirmCloseAll(BuildContext context) async =>
      !_mounted.any((guard) => guard.widget.isDirty()) ||
      await _confirmDiscard(context);

  static Future<bool> _confirmDiscard(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Descartar o que você preencheu?'),
          content: const Text('As informações ainda não foram salvas.'),
          actions: [
            TextButton(
              key: const Key('discard-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('CONTINUAR EDITANDO'),
            ),
            TextButton(
              key: const Key('discard-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('DESCARTAR'),
            ),
          ],
        ),
      ) ??
      false;

  @override
  State<DiscardGuard> createState() => _DiscardGuardState();
}

class _DiscardGuardState extends State<DiscardGuard> {
  @override
  void initState() {
    super.initState();
    DiscardGuard._mounted.add(this);
  }

  @override
  void dispose() {
    DiscardGuard._mounted.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) {
        return;
      }
      final navigator = Navigator.of(context);
      if (widget.isDirty() &&
          !await DiscardGuard._confirmDiscard(context)) {
        return;
      }
      if (navigator.mounted && navigator.canPop()) {
        navigator.pop();
      }
    },
    child: widget.child,
  );
}
