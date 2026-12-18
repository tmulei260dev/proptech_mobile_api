class PropertyType {
  final int id;
  final String name;

  const PropertyType({required this.id, required this.name});

  factory PropertyType.fromMap(Map<String, dynamic> map) {
    return PropertyType(id: map['id'] as int, name: map['name'] as String);
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name};
  }
}
