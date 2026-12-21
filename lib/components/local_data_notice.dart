import 'package:material_ui/material_ui.dart';

import '../theme/vet_plus_theme.dart';

/// Aviso de armazenamento local (privacidade dos dados).
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §7.
/// As duas redações são texto normativo (constituição § II) — não altere.
///
/// Obrigatório nas telas que criam dados importantes e no perfil; telas só de
/// consulta não o exibem. A versão completa é um card; a [compact] é uma linha
/// discreta, para os formulários de uso frequente (animal e evento).
class LocalDataNotice extends StatelessWidget {
  const LocalDataNotice({this.compact = false, super.key});

  /// Versão curta, sem card.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = VetPlusTokens.of(context);

    if (compact) {
      return Row(
        key: key ?? const Key('local-data-notice'),
        children: [
          Icon(Icons.info_outline, size: 16, color: tokens.sectionLabel),
          SizedBox(width: tokens.spacingSm),
          Expanded(
            child: Text(
              'Dados somente neste dispositivo; sem cópia automática.',
              style: TextStyle(fontSize: 13, color: tokens.sectionLabel),
            ),
          ),
        ],
      );
    }

    return Card(
      key: key ?? const Key('local-data-notice'),
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(tokens.spacingMd),
        child: Text(
          'Dados armazenados somente neste dispositivo. Não há cópia '
          'automática. Exporte o rebanho no perfil para não perder os dados se '
          'o aparelho for perdido ou o aplicativo, desinstalado. O Vet Plus '
          'só usa a internet para procurar atualizações do app e da lista de '
          'raças.',
          style: TextStyle(fontSize: 14, color: tokens.labelText),
        ),
      ),
    );
  }
}
