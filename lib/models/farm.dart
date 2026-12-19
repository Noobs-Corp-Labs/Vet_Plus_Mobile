class Farm {
  const Farm({
    required this.id,
    required this.name,
    required this.ownerProfileId,
    this.description,
  });

  final String id;
  final String name;
  final String? description;
  final String ownerProfileId;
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
