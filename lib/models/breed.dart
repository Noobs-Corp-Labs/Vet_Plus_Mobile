Object? _freezeJson(Object? value) {
  if (value is Map) {
    return Map<String, Object?>.unmodifiable(
      value.map(
        (key, nestedValue) => MapEntry(key as String, _freezeJson(nestedValue)),
      ),
    );
  }
  if (value is List) {
    return List<Object?>.unmodifiable(value.map(_freezeJson));
  }
  return value;
}

/// De onde veio a raça guardada no aparelho: da lista (base ou publicada) ou
/// de um arquivo `.vtp`. Só uma lista pode retirar uma raça `list`.
enum BreedSource { list, file }

class Breed {
  Breed({
    required this.id,
    required this.name,
    required this.type,
    required List<String> predominantColors,
    required this.temperament,
    required Map<String, Object?> morphology,
    required Map<String, Object?> production,
    required Map<String, Object?> reproduction,
    required Map<String, Object?> adaptation,
    required Map<String, Object?> health,
    required Map<String, Object?> efficiency,
    this.version = 1,
    this.offered = true,
    this.source = BreedSource.list,
  }) : predominantColors = List.unmodifiable(predominantColors),
       morphology = _freezeJson(morphology) as Map<String, Object?>,
       production = _freezeJson(production) as Map<String, Object?>,
       reproduction = _freezeJson(reproduction) as Map<String, Object?>,
       adaptation = _freezeJson(adaptation) as Map<String, Object?>,
       health = _freezeJson(health) as Map<String, Object?>,
       efficiency = _freezeJson(efficiency) as Map<String, Object?>;

  final String id;
  final String name;
  final String type;
  final List<String> predominantColors;
  final String temperament;
  final Map<String, Object?> morphology;
  final Map<String, Object?> production;
  final Map<String, Object?> reproduction;
  final Map<String, Object?> adaptation;
  final Map<String, Object?> health;
  final Map<String, Object?> efficiency;

  /// Número de versão da raça (≥ 1). Só vale a de número maior.
  final int version;

  /// `false` quando a lista deixou de oferecer a raça; os animais a mantêm.
  final bool offered;
  final BreedSource source;

  Breed copyWith({int? version, bool? offered, BreedSource? source}) => Breed(
    id: id,
    name: name,
    type: type,
    predominantColors: predominantColors,
    temperament: temperament,
    morphology: morphology,
    production: production,
    reproduction: reproduction,
    adaptation: adaptation,
    health: health,
    efficiency: efficiency,
    version: version ?? this.version,
    offered: offered ?? this.offered,
    source: source ?? this.source,
  );

  factory Breed.fromJson(Map<String, dynamic> json) => Breed(
    id: json['_id'] as String,
    name: json['name'] as String,
    type: json['type'] as String,
    predominantColors: List<String>.from(
      json['predominant_colors'] as List<dynamic>,
    ),
    temperament: json['temperament'] as String,
    morphology: Map<String, Object?>.from(json['morphology'] as Map),
    production: Map<String, Object?>.from(json['production'] as Map),
    reproduction: Map<String, Object?>.from(json['reproduction'] as Map),
    adaptation: Map<String, Object?>.from(json['adaptation'] as Map),
    health: Map<String, Object?>.from(json['health'] as Map),
    efficiency: Map<String, Object?>.from(json['efficiency'] as Map),
    version: json['version'] as int? ?? 1,
  );

  Map<String, Object?> toJson() => {
    '_id': id,
    'name': name,
    'type': type,
    'predominant_colors': predominantColors,
    'temperament': temperament,
    'morphology': morphology,
    'production': production,
    'reproduction': reproduction,
    'adaptation': adaptation,
    'health': health,
    'efficiency': efficiency,
    'version': version,
  };
}
