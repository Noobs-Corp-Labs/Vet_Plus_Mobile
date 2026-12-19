import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/breed.dart';

import '../theme/vet_plus_theme.dart';
import 'vet_dropdown_field.dart';

/// Seletor de raça: delega ao [VetDropdownField] para herdar a identidade
/// visual única do app (label, bordas, seta — FR-007).
///
/// A Key `breed-selector` é aplicada ao `DropdownButtonFormField` interno via
/// `fieldKey`, mantendo `find.byKey(const Key('breed-selector'))` funcional.
class BreedSelector extends StatelessWidget {
  const BreedSelector({
    required this.breeds,
    required this.value,
    required this.onChanged,
    this.validator,
    super.key,
  });

  final List<Breed> breeds;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    final dropdown = VetDropdownField<String>(
      label: 'Raça',
      fieldKey: const Key('breed-selector'),
      value: value,
      items: breeds
          .map(
            (breed) => DropdownMenuItem<String>(
              value: breed.id,
              child: Text(breed.name),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: validator,
    );

    // `VetDropdownField` exige `VetPlusTokens` do tema corrente (`!`). Quando o
    // host monta sem o tema do app (ex.: teste com `MaterialApp` puro), aplica
    // o tema padrão só em volta do campo — mesmo fallback de `status_chip.dart`.
    if (Theme.of(context).extension<VetPlusTokens>() != null) {
      return dropdown;
    }
    return Theme(data: VetPlusTheme.light, child: dropdown);
  }
}
