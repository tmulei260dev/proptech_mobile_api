class County {
  final int id;
  final String name;

  const County({required this.id, required this.name});

  factory County.fromMap(Map<String, dynamic> map) {
    return County(id: map['id'] as int, name: map['name'] as String);
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name};
  }
}
