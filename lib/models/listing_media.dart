class ListingMedia {
  final int id;
  final int listingId;
  final String mediaType;
  final String url;
  final String? altText;
  final int sortOrder;

  const ListingMedia({
    required this.id,
    required this.listingId,
    required this.mediaType,
    required this.url,
    required this.altText,
    required this.sortOrder,
  });

  factory ListingMedia.fromMap(Map<String, dynamic> map) {
    return ListingMedia(
      id: map['id'] as int,
      listingId: map['listing_id'] as int,
      mediaType: map['media_type'] as String,
      url: map['url'] as String,
      altText: map['alt_text'] as String?,
      sortOrder: map['sort_order'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'listing_id': listingId,
      'media_type': mediaType,
      'url': url,
      'alt_text': altText,
      'sort_order': sortOrder,
    };
  }
}
