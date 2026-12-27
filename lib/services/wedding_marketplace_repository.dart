import 'package:intl/intl.dart';

import '../core/services/supabase_service.dart';
import '../models/wedding_booking_model.dart';
import '../models/wedding_marketplace.dart';
import '../models/wedding_vendor_listing.dart';

class WeddingMarketplaceRepository {
  const WeddingMarketplaceRepository();

  Future<List<WeddingVendorListing>> listSylhetVendors() async {
    final rows = await SupabaseService.client
        .from('wedding_vendor_directory')
        .select()
        .order('business_name');
    return rows.map(WeddingVendorListing.fromJson).toList();
  }

  Future<List<WeddingVendorPackage>> listAdminPackages() async {
    final rows = await SupabaseService.client
        .from('wedding_vendor_packages')
        .select()
        .order('created_at', ascending: false);
    return rows.map(WeddingVendorPackage.fromJson).toList();
  }

  Future<List<WeddingVendorPackage>> listPackages({bool vendor = false}) async {
    final query = SupabaseService.client
        .from('wedding_vendor_packages')
        .select();
    final scoped = vendor
        ? query.eq('vendor_id', SupabaseService.currentUser!.id)
        : query.eq('published', true);
    final rows = await scoped.order('created_at', ascending: false);
    return rows.map(WeddingVendorPackage.fromJson).toList();
  }

  Future<List<WeddingPackageOrder>> listOrders({
    bool confirmedOnly = false,
  }) async {
    final query = SupabaseService.client
        .from('wedding_package_orders')
        .select();
    final scoped = confirmedOnly ? query.eq('status', 'confirmed') : query;
    final rows = await scoped.order(
      confirmedOnly ? 'confirmed_at' : 'created_at',
      ascending: false,
    );
    return rows.map(WeddingPackageOrder.fromJson).toList();
  }

  Future<void> savePackage(WeddingVendorPackage package) async {
    final table = SupabaseService.client.from('wedding_vendor_packages');
    final values = {
      'business_name': package.businessName,
      'title': package.title,
      'description': package.description,
      'price': package.price,
      'published': package.published,
      ...?package.venue?.toJson(),
      if (package.templateKey != null)
        'service_providers': package.serviceProviders,
      if (package.templateKey == null && package.budgetTier != null)
        'budget_tier': package.budgetTier!.name,
      if (package.templateKey == null &&
          (package.budgetTier != null || package.includedCategories.isNotEmpty))
        'included_categories': [
          for (final category in package.includedCategories) category.name,
        ],
    };
    if (package.version == 0) {
      await table.upsert({
        'id': package.id,
        if (package.templateKey != null) 'template_key': package.templateKey,
        ...values,
      }, ignoreDuplicates: true);
      return;
    }
    final updated = await table
        .update(values)
        .eq('id', package.id)
        .eq('version', package.version)
        .select('id')
        .maybeSingle();
    if (updated == null) {
      throw const FormatException(
        'This package changed. Close the form and refresh before editing.',
      );
    }
  }

  Future<Map<String, dynamic>?> loadWeddingManagerPlan(String weddingId) =>
      SupabaseService.client
          .from('wedding_manager_plans')
          .select()
          .eq('wedding_id', weddingId)
          .maybeSingle();

  Future<String?> saveWeddingManagerPlan(
    WeddingBookingModel booking, {
    required String? requestId,
  }) =>
      _saveWeddingManagerPlan('save_wedding_manager_plan', booking, requestId);

  Future<String?> startWeddingManagerPayment(
    WeddingBookingModel booking, {
    required String? requestId,
  }) => _saveWeddingManagerPlan(
    'start_wedding_manager_payment',
    booking,
    requestId,
  );

  Future<String?> _saveWeddingManagerPlan(
    String procedure,
    WeddingBookingModel booking,
    String? requestId,
  ) async {
    final package = booking.selectedPackage?.marketplacePackage;
    final choices =
        [
          booking.selectedVenue?.listing,
          booking.selectedCateringPackage?.listing,
          ...booking.selectedDecorations.map((item) => item.listing),
          ...booking.selectedMediaServices.map((item) => item.listing),
        ].whereType<WeddingVendorListing>().where(
          (listing) => package?.covers(listing.category) != true,
        );
    return await SupabaseService.client.rpc<String?>(
      procedure,
      params: {
        'p_profile': {
          'id': booking.weddingId,
          'bride_name': booking.brideName,
          'groom_name': booking.groomName,
          'bride_phone': booking.bridePhone,
          'groom_phone': booking.groomPhone,
          'wedding_date': DateFormat(
            'yyyy-MM-dd',
            'en',
          ).format(booking.weddingDate),
          'wedding_time': booking.weddingTime,
          'wedding_type': booking.weddingType.name,
          'expected_guest_count': booking.expectedGuestCount,
          'description': booking.description,
          'bride_photo_url': booking.bridePhotoUrl,
          'groom_photo_url': booking.groomPhotoUrl,
          'cover_photo_url': booking.coverPhotoUrl,
          'venue_name': booking.selectedVenue?.name,
          'venue_location': booking.selectedVenue?.location,
          'total_planned_budget': booking.totalPlannedBudget,
          'guests': [
            for (final guest in booking.guestsList)
              {
                'id': guest.id,
                'name': guest.name,
                'phone': guest.phone,
                'email': guest.email,
                'group_family': guest.groupFamily,
                'number_of_guests': guest.numberOfGuests,
                'is_invited': guest.isInvited,
                'rsvp_status': guest.rsvpStatus.name,
              },
          ],
        },
        'p_vendor_choices': [for (final listing in choices) listing.id],
        'p_food_requirements': booking.specialFoodRequirements,
        'p_package_id': package?.id,
        'p_package_version': package?.version,
        'p_request_id': requestId,
      },
    );
  }

  Future<({WeddingPackageOrder? order, bool dashboardUnlocked})>
  loadManagerPayment(String weddingId) async {
    final row = await SupabaseService.client.rpc<Map<String, dynamic>>(
      'get_wedding_manager_payment_status',
      params: {'p_wedding_id': weddingId},
    );
    final order = row['order'] as Map<String, dynamic>?;
    return (
      order: order == null ? null : WeddingPackageOrder.fromJson(order),
      dashboardUnlocked: row['dashboard_unlocked'] as bool,
    );
  }

  Future<Map<String, dynamic>> listIndividualQuoteRequests() => SupabaseService
      .client
      .rpc<Map<String, dynamic>>('list_wedding_individual_quote_requests');

  Future<void> setIndividualQuote({
    required String weddingId,
    required String vendorId,
    required num total,
  }) async {
    await SupabaseService.client.rpc(
      'set_wedding_individual_quote',
      params: {
        'p_wedding_id': weddingId,
        'p_vendor_id': vendorId,
        'p_total': total,
      },
    );
  }

  Future<void> placeOrder({
    required String requestId,
    required WeddingVendorPackage package,
    required DateTime eventDate,
    required String notes,
  }) async {
    await SupabaseService.client.rpc(
      'place_wedding_package_order',
      params: {
        'p_request_id': requestId,
        'p_package_id': package.id,
        'p_package_version': package.version,
        'p_event_date': DateFormat('yyyy-MM-dd', 'en').format(eventDate),
        'p_notes': notes,
      },
    );
  }

  Future<void> confirmOrder(String orderId) async {
    await SupabaseService.client.rpc(
      'confirm_wedding_package_order',
      params: {'p_order_id': orderId},
    );
  }
}
