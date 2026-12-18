import 'listing.dart';
import 'listing_media.dart';
import 'listing_amenity.dart';
import 'listing_charge.dart';

class ListingDetails {
  final Listing listing;
  final List<ListingMedia> media;
  final List<ListingAmenity> amenities;
  final List<ListingCharge> charges;

  const ListingDetails({
    required this.listing,
    required this.media,
    required this.amenities,
    required this.charges,
  });

  Map<String, dynamic> toJson() {
    return {
      ...listing.toJson(),

      'media': media.map((item) => item.toJson()).toList(),

      'amenities': amenities.map((item) => item.toJson()).toList(),

      'charges': charges.map((item) => item.toJson()).toList(),
    };
  }
}
