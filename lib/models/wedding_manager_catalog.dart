import 'wedding_booking_model.dart';
import 'wedding_marketplace.dart';
import 'wedding_vendor_listing.dart';

VenueModel directoryVenue(WeddingVendorListing item) => VenueModel(
  id: item.id,
  name: item.name,
  location: item.location,
  capacity: 0,
  rating: 0,
  price: item.price.toDouble(),
  venueType: VenueType.indoor,
  facilities: const [],
  imageUrl: '',
  description: item.description,
  listing: item,
);

VenueModel packageVenue(WeddingPackageVenue venue) => VenueModel(
  id: 'package-venue',
  name: venue.name,
  location: venue.area,
  capacity: 0,
  rating: 0,
  price: 0,
  venueType: VenueType.indoor,
  facilities: const [],
  imageUrl: '',
  description: venue.phone,
);

DecorationItemModel directoryDecoration(WeddingVendorListing item) =>
    DecorationItemModel(
      id: item.id,
      name: item.name,
      category: 'Wedding Decoration',
      themeName: item.priceScope,
      description: item.description,
      price: item.price.toDouble(),
      imageUrl: '',
      listing: item,
    );

CateringItemModel directoryCatering(WeddingVendorListing item) =>
    CateringItemModel(
      id: item.id,
      packageName: _offeringName(item),
      perPersonPrice: item.price.toDouble(),
      mainCourse: [item.description],
      appetizers: const [],
      riceDishes: const [],
      meatDishes: const [],
      fishDishes: const [],
      vegetables: const [],
      desserts: const [],
      drinks: const [],
      listing: item,
    );

PhotographyServiceModel directoryPhotography(WeddingVendorListing item) =>
    PhotographyServiceModel(
      id: item.id,
      title: _offeringName(item),
      studioName: item.name,
      contactInfo: item.phone,
      price: item.price.toDouble(),
      duration: 'Confirm with studio',
      description: item.description,
      listing: item,
    );

WeddingPackageModel marketplaceOption(WeddingVendorPackage item) =>
    WeddingPackageModel(
      id: item.id,
      name: item.title,
      tier: item.title,
      targetAudience: item.businessName,
      price: item.price.toDouble(),
      decorationSummary: '',
      cateringSummary: '',
      photographySummary: '',
      videographySummary: '',
      stageSummary: '',
      lightingSummary: '',
      soundSummary: '',
      marketplacePackage: item,
    );

String _offeringName(WeddingVendorListing item) =>
    item.offerTitle == null ? item.name : '${item.name} · ${item.offerTitle}';
