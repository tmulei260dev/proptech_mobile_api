class Locality {
  final int id;
  final int countyId;
  final String name;
  final String slug;
  final String countyName;

  const Locality({
    required this.id,
    required this.countyId,
    required this.name,
    required this.slug,
    required this.countyName,
  });

  factory Locality.fromMap(Map<String, dynamic> map) {
    return Locality(
      id: map['id'] as int,
      countyId: map['county_id'] as int,
      name: map['name'] as String,
      slug: map['slug'] as String,
      countyName: map['county_name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'county_id': countyId,
      'name': name,
      'slug': slug,
      'county_name': countyName,
    };
  }
}
