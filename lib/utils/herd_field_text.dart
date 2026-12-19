import '../models/herd.dart';
import 'animal_status_display.dart';
import 'date_text.dart';

/// Valor de um campo do animal como a pessoa o vê nas outras telas.
String herdFieldText(
  AnimalField field,
  String? value,
  String Function(String id) breedName,
) {
  if (value == null || value.trim().isEmpty) {
    return 'Vazio';
  }
  return switch (field) {
    AnimalField.status => displayAnimalStatus(value),
    AnimalField.breedId => breedName(value),
    AnimalField.birthDate => dayText(DateTime.parse(value)),
    _ => value,
  };
}
