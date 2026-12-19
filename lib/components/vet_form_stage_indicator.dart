import 'package:material_ui/material_ui.dart';

/// Indicador de etapa do cadastro: "Etapa {n} de {total}".
///
/// Texto normativo (constituição § IV, pt-BR): `Etapa 1 de 2` / `Etapa 2 de 2`
/// — ver `specs/005-local-user-auth/contracts/ui-keys.md`. Alinhado à esquerda,
/// estilo `bodySmall`, sem padding próprio (a tela controla o espaçamento).
class VetFormStageIndicator extends StatelessWidget {
  const VetFormStageIndicator({
    required this.current,
    required this.total,
    super.key,
  });

  /// Etapa corrente, 1-based.
  final int current;

  /// Total de etapas do fluxo (2 no cadastro da feature 005).
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        'Etapa $current de $total',
        style: theme.textTheme.bodySmall,
      ),
    );
  }
}
