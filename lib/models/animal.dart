import 'breed.dart';
import 'herd.dart';

class Animal {
  const Animal({
    required this.id,
    required this.farmId,
    required this.breed,
    required this.name,
    required this.description,
    required this.birthDate,
    required this.status,
    this.earTag,
    this.authorships = const [],
  });

  final String id;
  final String farmId;
  final String? earTag;
  final Breed breed;
  final String name;
  final String description;
  final DateTime birthDate;
  final String status;

  /// Quem foi o último a mudar cada dado.
  final Iterable<Authorship> authorships;

  factory Animal.fromJson(Map<String, dynamic> json) => Animal(
    id: json['_id'] as String,
    farmId: json['farm_id'] as String,
    earTag: json['ear_tag'] as String?,
    breed: Breed.fromJson(json['breed'] as Map<String, dynamic>),
    name: json['name'] as String,
    description: json['description'] as String,
    birthDate: DateTime.parse(json['birth_date'] as String),
    status: json['status'] as String,
  );
}

class AnimalCreate {
  const AnimalCreate({
    this.earTag,
    required this.breedId,
    required this.name,
    this.description = '',
    required this.birthDate,
    this.status,
  });

  final String? earTag;
  final String breedId;
  final String name;
  final String description;
  final DateTime birthDate;
  final String? status;

  Map<String, Object?> toJson() => {
    if (earTag != null) 'ear_tag': earTag,
    'breed_id': breedId,
    'name': name,
    'description': description,
    'birth_date': _dateOnly(birthDate),
    if (status != null) 'status': status,
  };

  static String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
