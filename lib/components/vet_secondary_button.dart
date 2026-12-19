import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

/// Botão de ação secundária (fundo transparente, borda e texto verdes).
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §2.
class VetSecondaryButton extends StatelessWidget {
  const VetSecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    // Key padrão no widget EXTERNO: o botão interno NÃO repete a Key, senão
    // `find.byKey` fica ambíguo (mesma Key em dois elementos da árvore).
    super.key = const Key('vet-secondary-button'),
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<VetPlusTokens>()!;
    final textTheme = Theme.of(context).textTheme;
    final foreground = tokens.secondaryAction;
    final side = BorderSide(color: tokens.secondaryAction, width: 1);

    return OutlinedButton(
      onPressed: onPressed,
      style: ButtonStyle(
        // Material desenha o rótulo/ícone a partir de foregroundColor; sem
        // isso o OutlinedButton usaria colorScheme.primary (#4FBF8B).
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            // Desabilitado: semantica padrão do Material (opacidade atenuada).
            return Color.alphaBlend(
              foreground.withValues(alpha: 0.38),
              Theme.of(context).colorScheme.surface,
            );
          }
          return foreground;
        }),
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return BorderSide(
              color: tokens.fieldBorderSubtle,
              width: 1,
            );
          }
          return side;
        }),
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusButton),
          ),
        ),
        textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      child: _buildChild(),
    );
  }

  Widget _buildChild() {
    if (icon == null) {
      return Text(label);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Text(label),
      ],
    );
  }
}
