class Event {
  const Event({
    required this.id,
    required this.animalId,
    required this.type,
    required this.description,
    required this.eventDate,
  });

  final String id;
  final String animalId;
  final String type;
  final String description;
  final DateTime eventDate;

  factory Event.fromJson(Map<String, dynamic> json) => Event(
    id: json['_id'] as String,
    animalId: json['animal_id'] as String,
    type: json['type'] as String,
    description: json['description'] as String,
    eventDate: DateTime.parse(json['event_date'] as String),
  );
}

class EventCreate {
  const EventCreate({
    required this.animalId,
    this.type = 'Geral',
    required this.description,
    this.eventDate,
  });

  final String animalId;
  final String type;
  final String description;
  final DateTime? eventDate;

  Map<String, Object?> toJson() => {
    'animal_id': animalId,
    'type': type,
    'description': description,
    if (eventDate != null) 'event_date': eventDate!.toIso8601String(),
  };
}
