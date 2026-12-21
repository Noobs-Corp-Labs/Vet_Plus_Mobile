import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/utils/plain_text.dart';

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

  /// Todas as raças do aparelho; o seletor oferece só as oferecidas e a atual.
  final List<Breed> breeds;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    // Uma raça que a lista retirou continua aparecendo para o animal que a usa,
    // para o valor não se perder; ao trocar de raça, ela some.
    final shown = [
      for (final breed in breeds)
        if (breed.offered || breed.id == value) breed,
    ]..sort((a, b) => plainText(a.name).compareTo(plainText(b.name)));
    return VetDropdownField<String>(
      label: 'Raça',
      fieldKey: const Key('breed-selector'),
      value: value,
      items: shown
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
  }
}
