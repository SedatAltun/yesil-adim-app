class Faculty {
  const Faculty({
    required this.id,
    required this.name,
    required this.shortName,
    required this.icon,
  });

  final int id;
  final String name;
  final String shortName;
  final String icon;

  factory Faculty.fromMap(Map<String, dynamic> map) {
    return Faculty(
      id: (map['id'] as num).toInt(),
      name: map['name'] as String? ?? '',
      shortName: map['short_name'] as String? ?? '',
      icon: map['icon'] as String? ?? 'school',
    );
  }
}
