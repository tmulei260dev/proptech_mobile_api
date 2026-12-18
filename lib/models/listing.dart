class Listing {
  final int id;
  final String title;
  final String slug;
  final String? description;
  final String monthlyRent;
  final String deposit;
  final DateTime? availableFrom;
  final DateTime? lastConfirmedAt;
  final DateTime? publishedAt;
  final int? bedrooms;
  final int? bathrooms;
  final int typeId;
  final String propertyType;
  final int localityId;
  final String localityName;
  final int countyId;
  final String countyName;
  final String? thumbnailUrl;

  const Listing({
    required this.id,
    required this.title,
    required this.slug,
    required this.description,
    required this.monthlyRent,
    required this.deposit,
    required this.availableFrom,
    required this.lastConfirmedAt,
    required this.publishedAt,
    required this.bedrooms,
    required this.bathrooms,
    required this.typeId,
    required this.propertyType,
    required this.localityId,
    required this.localityName,
    required this.countyId,
    required this.countyName,
    this.thumbnailUrl,
  });

  factory Listing.fromMap(Map<String, dynamic> map) {
    return Listing(
      id: map['id'] as int,
      title: map['title'] as String,
      slug: map['slug'] as String,
      description: map['description'] as String?,
      monthlyRent: map['monthly_rent'].toString(),
      deposit: map['deposit'].toString(),
      availableFrom: _parseDate(map['available_from']),
      lastConfirmedAt: _parseDate(map['last_confirmed_at']),
      publishedAt: _parseDate(map['published_at']),
      bedrooms: map['bedrooms'] as int?,
      bathrooms: map['bathrooms'] as int?,
      typeId: map['type_id'] as int,
      propertyType: map['property_type'] as String,
      localityId: map['locality_id'] as int,
      localityName: map['locality_name'] as String,
      countyId: map['county_id'] as int,
      countyName: map['county_name'] as String,
      thumbnailUrl: map['thumbnail_url'] as String?,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is DateTime) {
      return value;
    }

    return DateTime.parse(value.toString());
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'slug': slug,
      'description': description,
      'monthly_rent': monthlyRent,
      'deposit': deposit,
      'currency': 'KES',
      'available_from': availableFrom?.toIso8601String().split('T').first,
      'last_confirmed_at': lastConfirmedAt?.toUtc().toIso8601String(),
      'published_at': publishedAt?.toUtc().toIso8601String(),
      'bedrooms': bedrooms,
      'bathrooms': bathrooms,
      'type_id': typeId,
      'property_type': propertyType,
      'locality_id': localityId,
      'locality_name': localityName,
      'county_id': countyId,
      'county_name': countyName,
      'thumbnail_url': thumbnailUrl,
    };
  }
}
