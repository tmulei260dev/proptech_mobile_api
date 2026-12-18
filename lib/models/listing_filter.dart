enum ListingSort {
  newest,
  oldest,
  rentAsc,
  rentDesc,
  bedroomsAsc,
  bedroomsDesc,
}

class ListingFilter {
  final String? search;
  final int? countyId;
  final int? localityId;
  final int? typeId;
  final int? bedrooms;
  final int? bathrooms;
  final String? minRent;
  final String? maxRent;
  final DateTime? availableFrom;
  final ListingSort sort;

  const ListingFilter({
    this.search,
    this.countyId,
    this.localityId,
    this.typeId,
    this.bedrooms,
    this.bathrooms,
    this.minRent,
    this.maxRent,
    this.availableFrom,
    this.sort = ListingSort.newest,
  });

  factory ListingFilter.fromQueryParameters(Map<String, String> params) {
    final rawSearch = params['search']?.trim();

    final search = rawSearch == null || rawSearch.isEmpty ? null : rawSearch;

    if (search != null && search.length > 100) {
      throw ArgumentError('Search must not exceed 100 characters.');
    }

    final minRent = _parseRent(params['min_rent'], 'min_rent');
    final maxRent = _parseRent(params['max_rent'], 'max_rent');

    if (minRent != null &&
        maxRent != null &&
        double.parse(minRent) > double.parse(maxRent)) {
      throw ArgumentError('Minimum rent cannot exceed maximum rent.');
    }

    return ListingFilter(
      search: search,
      countyId: _parseInteger(params['county_id'], 'county_id', minimum: 1),
      localityId: _parseInteger(
        params['locality_id'],
        'locality_id',
        minimum: 1,
      ),
      typeId: _parseInteger(params['type_id'], 'type_id', minimum: 1),
      bedrooms: _parseInteger(
        params['bedrooms'],
        'bedrooms',
        minimum: 0,
        maximum: 100,
      ),
      bathrooms: _parseInteger(
        params['bathrooms'],
        'bathrooms',
        minimum: 0,
        maximum: 100,
      ),
      minRent: minRent,
      maxRent: maxRent,
      availableFrom: _parseDate(params['available_from']),
      sort: _parseSort(params['sort']),
    );
  }

  static int? _parseInteger(
    String? value,
    String name, {
    required int minimum,
    int maximum = 2147483647,
  }) {
    if (value == null) {
      return null;
    }

    final parsed = int.tryParse(value);

    if (!RegExp(r'^[0-9]+$').hasMatch(value) ||
        parsed == null ||
        parsed < minimum ||
        parsed > maximum) {
      throw ArgumentError(
        '$name must be an integer between '
        '$minimum and $maximum.',
      );
    }

    return parsed;
  }

  static String? _parseRent(String? value, String name) {
    if (value == null) {
      return null;
    }

    final validFormat = RegExp(r'^[0-9]{1,9}(\.[0-9]{1,2})?$');

    if (!validFormat.hasMatch(value)) {
      throw ArgumentError(
        '$name must be a non-negative amount '
        'with at most two decimal places.',
      );
    }

    return value;
  }

  static DateTime? _parseDate(String? value) {
    if (value == null) {
      return null;
    }

    if (!RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(value)) {
      throw ArgumentError('available_from must use YYYY-MM-DD format.');
    }

    final date = DateTime.tryParse(value);

    if (date == null ||
        date.year < 1 ||
        date.toIso8601String().split('T').first != value) {
      throw ArgumentError('available_from must be a valid calendar date.');
    }

    return date;
  }

  static ListingSort _parseSort(String? value) {
    switch (value ?? 'newest') {
      case 'newest':
        return ListingSort.newest;

      case 'oldest':
        return ListingSort.oldest;

      case 'rent_asc':
        return ListingSort.rentAsc;

      case 'rent_desc':
        return ListingSort.rentDesc;

      case 'bedrooms_asc':
        return ListingSort.bedroomsAsc;

      case 'bedrooms_desc':
        return ListingSort.bedroomsDesc;

      default:
        throw ArgumentError(
          'Invalid sort option. Supported values are: '
          'newest, oldest, rent_asc, rent_desc, '
          'bedrooms_asc and bedrooms_desc.',
        );
    }
  }
}
