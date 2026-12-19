import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/models/herd.dart';

/// Escolhe os animais de uma exportação parcial; devolve os ids marcados.
class HerdAnimalPickerScreen extends StatefulWidget {
  const HerdAnimalPickerScreen({
    required this.animals,
    required this.selected,
    super.key,
  });

  final List<HerdAnimal> animals;
  final Set<String> selected;

  @override
  State<HerdAnimalPickerScreen> createState() => _HerdAnimalPickerScreenState();
}

class _HerdAnimalPickerScreenState extends State<HerdAnimalPickerScreen> {
  late final Set<String> _selected = {...widget.selected};
  late final List<HerdAnimal> _sorted = [...widget.animals]
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  late final _search = TextEditingController()
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(String id, bool selected) => setState(
    () => selected ? _selected.add(id) : _selected.remove(id),
  );

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final visible = [
      for (final animal in _sorted)
        if (animal.name.toLowerCase().contains(query) ||
            (animal.earTag?.toLowerCase().contains(query) ?? false))
          animal,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Escolher animais')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: VetTextField(
                key: const Key('export-animals-search'),
                label: 'Buscar',
                hintText: 'Buscar por nome ou brinco',
                controller: _search,
                suffixIcon: const Icon(Icons.search),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: visible.length,
                itemBuilder: (context, index) {
                  final animal = visible[index];
                  return CheckboxListTile(
                    key: Key('export-animal-${animal.id}'),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(animal.name),
                    subtitle: animal.earTag == null
                        ? null
                        : Text(animal.earTag!),
                    value: _selected.contains(animal.id),
                    onChanged: (value) => _toggle(animal.id, value ?? false),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: VetPrimaryButton(
                  key: const Key('export-animals-done'),
                  label: _selected.isEmpty
                      ? 'USAR TODOS'
                      : 'USAR ${_selected.length}',
                  onPressed: () => Navigator.of(context).pop(_selected),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
