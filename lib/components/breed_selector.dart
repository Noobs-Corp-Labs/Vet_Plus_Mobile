import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/breed.dart';

class BreedSelector extends StatelessWidget {
  const BreedSelector({
    required this.breeds,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final List<Breed> breeds;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    key: const Key('breed-selector'),
    decoration: const InputDecoration(labelText: 'Raça'),
    initialValue: value,
    items: breeds
        .map(
          (breed) => DropdownMenuItem<String>(
            value: breed.id,
            child: Text(breed.name),
          ),
        )
        .toList(),
    onChanged: onChanged,
  );
}
