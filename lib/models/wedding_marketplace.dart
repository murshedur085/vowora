import 'wedding_vendor_listing.dart';

enum WeddingPackageBudgetTier {
  low('Low', 'Classic'),
  medium('Medium', 'Signature'),
  high('High', 'Premium');

  const WeddingPackageBudgetTier(this.label, this.style);

  final String label;
  final String style;

  static WeddingPackageBudgetTier? fromName(String? name) =>
      values.where((tier) => tier.name == name).firstOrNull;
}

class WeddingPackageVenue {
  const WeddingPackageVenue({
    required this.name,
    required this.area,
    required this.phone,
  });

  final String name;
  final String area;
  final String phone;

  static WeddingPackageVenue? fromJson(Map<String, dynamic> json) {
    final name = json['venue_name'] as String?;
    if (name == null) return null;
    return WeddingPackageVenue(
      name: name,
      area: json['venue_area'] as String,
      phone: json['venue_phone'] as String,
    );
  }

  Map<String, String> toJson() => {
    'venue_name': name,
    'venue_area': area,
    'venue_phone': phone,
  };
}

class WeddingVendorPackage {
  const WeddingVendorPackage({
    required this.id,
    required this.businessName,
    required this.title,
    required this.description,
    required this.price,
    required this.published,
    required this.version,
    this.templateKey,
    this.venue,
    this.serviceProviders = const {},
    this.budgetTier,
    this.includedCategories = const {},
  });

  final String id;
  final String businessName;
  final String title;
  final String description;
  final num price;
  final bool published;
  final int version;
  final String? templateKey;
  final WeddingPackageVenue? venue;
  final Map<String, String> serviceProviders;
  final WeddingPackageBudgetTier? budgetTier;
  final Set<WeddingVendorCategory> includedCategories;

  WeddingPackageBudgetTier? get displayTier => switch (templateKey) {
    'essentials' => WeddingPackageBudgetTier.low,
    'signature' => WeddingPackageBudgetTier.medium,
    'grand' => WeddingPackageBudgetTier.high,
    _ => budgetTier,
  };

  bool covers(WeddingVendorCategory category) =>
      templateKey != null || includedCategories.contains(category);

  factory WeddingVendorPackage.fromJson(
    Map<String, dynamic> json,
  ) => WeddingVendorPackage(
    id: json['id'] as String,
    businessName: json['business_name'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    price: json['price'] as num,
    published: json['published'] as bool,
    version: json['version'] as int,
    budgetTier: WeddingPackageBudgetTier.fromName(
      json['budget_tier'] as String?,
    ),
    includedCategories: {
      for (final value in (json['included_categories'] as List? ?? const []))
        WeddingVendorCategory.values.byName(value as String),
    },
    templateKey: json['template_key'] as String?,
    venue: WeddingPackageVenue.fromJson(json),
    serviceProviders:
        (json['service_providers'] as Map?)?.cast<String, String>() ?? const {},
  );
}

class WeddingPackageOrder {
  const WeddingPackageOrder({
    required this.id,
    required this.clientName,
    required this.businessName,
    required this.packageTitle,
    required this.packageDescription,
    required this.price,
    required this.eventDate,
    required this.notes,
    required this.confirmedAt,
    this.venue,
    this.serviceProviders = const {},
  });

  final String id;
  final String clientName;
  final String businessName;
  final String packageTitle;
  final String packageDescription;
  final num price;
  final DateTime eventDate;
  final String notes;
  final DateTime? confirmedAt;
  final WeddingPackageVenue? venue;
  final Map<String, String> serviceProviders;

  bool get isConfirmed => confirmedAt != null;

  factory WeddingPackageOrder.fromJson(Map<String, dynamic> json) =>
      WeddingPackageOrder(
        id: json['id'] as String,
        clientName: json['client_name'] as String,
        businessName: json['business_name'] as String,
        packageTitle: json['package_title'] as String,
        packageDescription: json['package_description'] as String,
        price: json['price'] as num,
        eventDate: DateTime.parse(json['event_date'] as String),
        notes: json['notes'] as String,
        confirmedAt: DateTime.tryParse(json['confirmed_at'] as String? ?? ''),
        venue: WeddingPackageVenue.fromJson(json),
        serviceProviders:
            (json['service_providers'] as Map?)?.cast<String, String>() ??
            const {},
      );
}
