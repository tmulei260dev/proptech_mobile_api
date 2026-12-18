class ListingAmenity {
  final int listingId;
  final int amenityId;
  final String amenityName;

  const ListingAmenity({
    required this.listingId,
    required this.amenityId,
    required this.amenityName,
  });

  factory ListingAmenity.fromMap(Map<String, dynamic> map) {
    return ListingAmenity(
      listingId: map['listing_id'] as int,
      amenityId: map['amenity_id'] as int,
      amenityName: map['amenity_name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'listing_id': listingId,
      'amenity_id': amenityId,
      'amenity_name': amenityName,
    };
  }
}
