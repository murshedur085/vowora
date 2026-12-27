enum WeddingVendorCategory {
  venue('Venues'),
  catering('Catering'),
  decoration('Decoration'),
  photography('Photography');

  const WeddingVendorCategory(this.label);
  final String label;
}

class WeddingVendorListing {
  const WeddingVendorListing({
    required this.category,
    required this.name,
    required this.location,
    required this.description,
    required this.phone,
    required this.source,
    required this.sourceType,
    required this.contactSource,
    required this.checkedOn,
    required this.price,
    required this.estimated,
    required this.priceScope,
    this.key,
    this.photo,
    this.photoSource,
    this.offerTitle,
    this.additionalOffering = false,
  });

  final WeddingVendorCategory category;
  final String name;
  final String location;
  final String description;
  final String phone;
  final Uri source;
  final String sourceType;
  final Uri? contactSource;
  final DateTime checkedOn;
  final int price;
  final bool estimated;
  final String priceScope;
  final String? key;
  final Uri? photo;
  final Uri? photoSource;
  final String? offerTitle;
  final bool additionalOffering;

  String get id => '${category.name}:${key ?? name}';

  bool get pricedPerGuest => category == WeddingVendorCategory.catering;

  int estimateForGuests(int guests) => pricedPerGuest ? price * guests : price;

  factory WeddingVendorListing.fromJson(Map<String, dynamic> row) {
    final additionalSource = row['contact_source_url'] as String?;
    final photo = row['photo_url'] as String?;
    final photoSource = row['photo_source_url'] as String?;
    return WeddingVendorListing(
      key: row['vendor_key'] as String?,
      photo: photo == null ? null : Uri.tryParse(photo),
      photoSource: photoSource == null ? null : Uri.tryParse(photoSource),
      offerTitle: row['offer_title'] as String?,
      additionalOffering: row['additional_offering'] as bool? ?? false,
      category: WeddingVendorCategory.values.byName(row['category'] as String),
      name: row['business_name'] as String,
      location: row['location'] as String,
      description: row['description'] as String,
      phone: row['phone'] as String,
      source: Uri.parse(row['source_url'] as String),
      sourceType: row['source_type'] as String,
      contactSource: additionalSource == null
          ? null
          : Uri.parse(additionalSource),
      checkedOn: DateTime.parse(row['checked_on'] as String),
      price: row['price_bdt'] as int,
      estimated: row['price_basis'] == 'estimate',
      priceScope: row['price_scope'] as String,
    );
  }
}
