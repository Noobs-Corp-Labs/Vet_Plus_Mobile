class AnimalStatus {
  const AnimalStatus({
    required this.id,
    required this.label,
    required this.isActive,
    required this.sortOrder,
  });

  final String id;
  final String label;
  final bool isActive;
  final int sortOrder;

  factory AnimalStatus.fromJson(Map<String, dynamic> json) => AnimalStatus(
    id: json['_id'] as String,
    label: json['label'] as String,
    isActive: json['is_active'] as bool,
    sortOrder: json['sort_order'] as int,
  );
}
