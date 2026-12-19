class Event {
  const Event({
    required this.id,
    required this.animalId,
    required this.type,
    required this.description,
    required this.eventDate,
    this.createdAt,
  });

  final String id;
  final String animalId;
  final String type;
  final String description;
  final DateTime eventDate;
  final DateTime? createdAt;

  factory Event.fromJson(Map<String, dynamic> json) => Event(
    id: json['_id'] as String,
    animalId: json['animal_id'] as String,
    type: json['type'] as String,
    description: json['description'] as String,
    eventDate: DateTime.parse(json['event_date'] as String),
    createdAt: json['created_at'] != null
        ? DateTime.parse(json['created_at'] as String)
        : null,
  );
}

class EventCreate {
  const EventCreate({
    required this.animalId,
    this.type = 'Geral',
    required this.description,
    this.eventDate,
    required this.createdAt,
  });

  final String animalId;
  final String type;
  final String description;
  final DateTime? eventDate;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'animal_id': animalId,
    'type': type,
    'description': description,
    if (eventDate != null) 'event_date': eventDate!.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
  };
}
