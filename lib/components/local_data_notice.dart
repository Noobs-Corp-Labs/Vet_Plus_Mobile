import 'package:material_ui/material_ui.dart';

import '../theme/vet_plus_theme.dart';

/// Aviso de armazenamento local (privacidade dos dados).
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §7.
/// As duas redações são texto normativo (constituição § II) — não altere.
///
/// Aparece sobre fundo verde (compact, dentro do AppBar da lista) e sobre
/// `#F6F8F5` (formulários). Por isso o card usa [Colors.white] sólido: branco
/// contrasta com os dois contextos, o que `brandBackground` (#F6F8F5) não faz
/// sobre o fundo de formulário.
class LocalDataNotice extends StatelessWidget {
  const LocalDataNotice({this.compact = false, super.key});

  /// Versão de uma linha para espaços apertados (AppBar da lista).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = _tokensOf(context);

    return Card(
      key: key ?? const Key('local-data-notice'),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(tokens.spacingMd),
        child: Text(
          compact
              ? 'Dados somente neste dispositivo; '
                    'sem sincronização.'
              : 'Dados armazenados somente neste dispositivo. '
                    'Não há sincronização nem backup; ao limpar os dados do '
                    'aplicativo ou desinstalá-lo, eles podem ser perdidos '
                    'permanentemente.',
          style: TextStyle(
            fontSize: 14,
            color: tokens.labelText,
          ),
        ),
      ),
    );
  }
}

/// Tokens do tema corrente, com fallback para o tema do app quando o host
/// monta o widget sem [VetPlusTokens] (mesmo padrão de `status_chip.dart`).
VetPlusTokens _tokensOf(BuildContext context) =>
    Theme.of(context).extension<VetPlusTokens>() ??
    VetPlusTheme.light.extension<VetPlusTokens>()!;
