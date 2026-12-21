import 'herd.dart';

class Farm {
  const Farm({
    required this.id,
    required this.name,
    required this.ownerProfileId,
    this.description,
    this.createdBy,
  });

  final String id;
  final String name;
  final String? description;
  final String ownerProfileId;

  /// `null` quando não se sabe quem cadastrou (research D6 da spec 012).
  final Author? createdBy;
}

class FarmCreate {
  const FarmCreate({required this.name, this.description});

  final String name;
  final String? description;

  Map<String, Object?> toJson() => {
    'name': name,
    'description': description,
  };
}
