class ListingCharge {
  final int id;
  final int listingId;
  final String name;
  final String amount;
  final String frequency;
  final bool isRequired;

  const ListingCharge({
    required this.id,
    required this.listingId,
    required this.name,
    required this.amount,
    required this.frequency,
    required this.isRequired,
  });

  factory ListingCharge.fromMap(Map<String, dynamic> map) {
    return ListingCharge(
      id: map['id'] as int,
      listingId: map['listing_id'] as int,
      name: map['name'] as String,
      amount: map['amount'].toString(),
      frequency: map['frequency'] as String,
      isRequired: map['required'] as bool,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'listing_id': listingId,
      'name': name,
      'amount': amount,
      'currency': 'KES',
      'frequency': frequency,
      'required': isRequired,
    };
  }
}
