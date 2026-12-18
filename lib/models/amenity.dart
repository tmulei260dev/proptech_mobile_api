class Amenity {
  final int id;
  final String name;

  const Amenity({required this.id, required this.name});

  factory Amenity.fromMap(Map<String, dynamic> map) {
    return Amenity(id: map['id'] as int, name: map['name'] as String);
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name};
  }
}
