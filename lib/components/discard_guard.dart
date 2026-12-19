import 'package:material_ui/material_ui.dart';

/// Pergunta antes de fechar a rota quando há preenchimento não salvo.
///
/// Cobre o botão voltar e o toque fora de uma folha. Um `Navigator.pop`
/// explícito (depois de salvar, ou no botão CANCELAR) não passa por aqui.
class DiscardGuard extends StatelessWidget {
  const DiscardGuard({required this.isDirty, required this.child, super.key});

  /// Consultado só na hora de sair; não precisa notificar mudanças.
  final bool Function() isDirty;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) {
        return;
      }
      final navigator = Navigator.of(context);
      if (isDirty() && !await _confirmDiscard(context)) {
        return;
      }
      if (navigator.mounted && navigator.canPop()) {
        navigator.pop();
      }
    },
    child: child,
  );

  Future<bool> _confirmDiscard(BuildContext context) async =>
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
}
