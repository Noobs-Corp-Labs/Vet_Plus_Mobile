import 'package:material_ui/material_ui.dart';

import '../theme/vet_plus_theme.dart';

/// Selo do tipo de evento: círculo 40 px com ícone + rótulo opcional 14 px.
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §7.
/// Visual por tipo em `VetPlusTokens.eventTypeVisuals` (`data-model.md` §4).
/// Tipos desconhecidos caem no visual `Geral` (cinza, `Icons.list`) — nunca
/// lança.
class EventTypeBadge extends StatelessWidget {
  const EventTypeBadge({
    required this.typeId,
    this.showLabel = false,
    super.key,
  });

  /// Valor gravado do tipo (ex.: `Nutricional`, `Reprodutivo`, `Saúde`).
  final String typeId;

  /// Exibe o [typeId] ao lado do círculo quando `true`.
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = _tokensOf(context);
    final visual = tokens.eventTypeVisuals[typeId] ?? _fallbackVisual(tokens);

    final circle = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: visual.background,
        shape: BoxShape.circle,
      ),
      child: Icon(visual.icon, color: visual.foreground, size: 20),
    );

    final Widget child;
    if (showLabel) {
      child = Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          circle,
          SizedBox(width: tokens.spacingXs),
          Text(
            typeId,
            style: TextStyle(fontSize: 14, color: visual.foreground),
          ),
        ],
      );
    } else {
      child = circle;
    }

    return KeyedSubtree(
      key: key ?? const Key('event-type-badge'),
      child: child,
    );
  }
}

/// Visual de fallback (`data-model.md` §4): o mesmo do tipo `Geral`, lido dos
/// tokens para não duplicar literais.
EventVisual _fallbackVisual(VetPlusTokens tokens) =>
    tokens.eventTypeVisuals['Geral'] ??
    const EventVisual(
      background: Color(0xFFE6E6E4),
      foreground: Color(0xFF3F3F3D),
      icon: Icons.list,
    );

/// Tokens do tema corrente, com fallback para o tema do app quando o host
/// monta o widget sem [VetPlusTokens] (mesmo padrão de `status_chip.dart`).
VetPlusTokens _tokensOf(BuildContext context) =>
    Theme.of(context).extension<VetPlusTokens>() ??
    VetPlusTheme.light.extension<VetPlusTokens>()!;
