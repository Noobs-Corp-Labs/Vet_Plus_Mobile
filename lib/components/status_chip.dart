import 'package:material_ui/material_ui.dart';

import '../theme/vet_plus_theme.dart';
import '../utils/animal_status_display.dart';

/// Selo de status do animal: ponto colorido 8 px + rótulo 14 px.
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §6.
/// Visual por status em `VetPlusTokens.statusVisuals` (`data-model.md` §3).
/// Ids desconhecidos caem no visual neutro e exibem o id bruto — nunca lança.
class StatusChip extends StatelessWidget {
  const StatusChip({required this.statusId, this.label, super.key});

  /// Valor gravado do status (ex.: `Disponivel`, `Fim da Vida`).
  final String statusId;

  /// Texto do chip; default = [displayAnimalStatus] do [statusId].
  final String? label;

  @override
  Widget build(BuildContext context) {
    final tokens = _tokensOf(context);
    final visual = tokens.statusVisuals[statusId] ?? _neutralVisual(tokens);
    final text = label ?? displayAnimalStatus(statusId);

    return Container(
      key: key ?? const Key('status-chip'),
      padding: EdgeInsets.symmetric(
        horizontal: tokens.spacingSm,
        vertical: tokens.spacingXs,
      ),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: visual.dot,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: tokens.spacingXs),
          Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: visual.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// Visual neutro do fallback (`data-model.md` §3): o mesmo do status
/// `Fim da Vida`, lido dos tokens para não duplicar literais.
StatusVisual _neutralVisual(VetPlusTokens tokens) =>
    tokens.statusVisuals['Fim da Vida'] ??
    const StatusVisual(
      background: Color(0xFFE6E6E4),
      dot: Color(0xFF7A7A76),
      text: Color(0xFF3F3F3D),
    );

/// Tokens do tema corrente, com fallback para o tema do app quando o host
/// monta o widget sem [VetPlusTokens] (mesmo padrão de `home_screen.dart`).
VetPlusTokens _tokensOf(BuildContext context) =>
    Theme.of(context).extension<VetPlusTokens>() ??
    VetPlusTheme.light.extension<VetPlusTokens>()!;
