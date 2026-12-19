import 'package:material_ui/material_ui.dart';

import '../theme/vet_plus_theme.dart';

/// Botão de ação principal: fundo `colorScheme.primary`, texto `onHighlight`.
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §1.
/// `onPressed == null` mantém o botão desabilitado (comportamento do [FilledButton]).
class VetPrimaryButton extends StatelessWidget {
  const VetPrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    // Key padrão no widget EXTERNO: o botão interno NÃO repete a Key, senão
    // `find.byKey` fica ambíguo (mesma Key em dois elementos da árvore).
    super.key = const Key('vet-primary-button'),
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<VetPlusTokens>()!;

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: tokens.onHighlight,
        disabledBackgroundColor: theme.colorScheme.primary.withValues(
          alpha: 0.38,
        ),
        disabledForegroundColor: tokens.onHighlight.withValues(alpha: 0.38),
        minimumSize: const Size(0, 48),
        padding: EdgeInsets.symmetric(horizontal: tokens.spacingLg),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radiusButton),
        ),
        textStyle: theme.textTheme.labelLarge,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 20, color: tokens.onHighlight),
            SizedBox(width: tokens.spacingSm),
          ],
          Text(label),
        ],
      ),
    );
  }
}
