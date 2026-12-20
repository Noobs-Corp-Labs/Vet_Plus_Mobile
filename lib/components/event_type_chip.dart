import 'package:material_ui/material_ui.dart';

import '../theme/vet_plus_theme.dart';

/// Botão de escolha de um tipo de evento, com o ícone e a cor do tipo.
///
/// A escolha aparece no fundo e na espessura da borda; o ícone nunca some.
class EventTypeChip extends StatelessWidget {
  const EventTypeChip({
    required this.type,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// Valor gravado do tipo, que também é o rótulo.
  final String type;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final visual = VetPlusTokens.of(context).eventVisual(type);
    return ChoiceChip(
      avatar: Icon(visual.icon, color: visual.foreground, size: 18),
      label: Text(type),
      selected: selected,
      showCheckmark: false,
      selectedColor: visual.background,
      labelStyle: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
      ),
      // A borda engrossa para fora (1 dp por dentro nos dois casos): escolher
      // não muda a largura do botão nem a quebra das linhas.
      side: selected
          ? BorderSide(color: visual.foreground, width: 2.5, strokeAlign: 0.2)
          : BorderSide(color: visual.foreground),
      // Alvo de toque >= 48dp.
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onSelected: (_) => onSelected(),
    );
  }
}
