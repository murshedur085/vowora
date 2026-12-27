import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../core/services/supabase_database_service.dart';
import '../models/wedding_booking_model.dart';
import '../models/wedding_manager_catalog.dart';
import '../models/wedding_marketplace.dart';
import '../models/wedding_vendor_listing.dart';
import '../services/wedding_marketplace_repository.dart';

class WeddingWizardProvider extends ChangeNotifier {
  int _currentStep =
      0; // 0: Entry, 1: Details, 2: Venue, 3: Package, 4: Decor, 5: Catering, 6: Guests, 7: Photography, 8: Entertainment, 9: Checklist, 10: Budget, 11: Invitation, 12: Payment, 13: Summary, 14: Confirmation, 15: Main Dashboard

  late WeddingBookingModel _booking;

  final WeddingMarketplaceRepository repository;
  List<WeddingVendorListing> _directory = const [];
  List<WeddingVendorPackage> _publishedPackages = const [];
  Future<List<WeddingVendorListing>>? _directoryLoad;
  Future<List<WeddingVendorPackage>>? _packageLoad;
  late List<WeddingNotificationModel> _notifications;
  bool savingPlan = false;
  bool managerPlanUnavailable = false;
  String? planError;
  String? _requestId;
  VenueModel? _venueBeforePackage;

  int get currentStep => _currentStep;
  WeddingBookingModel get booking => _booking;
  WeddingVendorPackage? get marketplacePackage =>
      booking.selectedPackage?.marketplacePackage;
  bool get usesCompletePackage => marketplacePackage?.templateKey != null;

  Iterable<WeddingVendorListing> _byCategory(WeddingVendorCategory category) =>
      _directory.where(
        (listing) =>
            listing.category == category && !listing.additionalOffering,
      );

  List<VenueModel> get venues =>
      _byCategory(WeddingVendorCategory.venue).map(directoryVenue).toList();
  List<WeddingPackageModel> get packages =>
      _publishedPackages.map(marketplaceOption).toList();
  List<DecorationItemModel> get decorations => _byCategory(
    WeddingVendorCategory.decoration,
  ).map(directoryDecoration).toList();
  List<CateringItemModel> get cateringPackages => _byCategory(
    WeddingVendorCategory.catering,
  ).map(directoryCatering).toList();
  List<PhotographyServiceModel> get photographyServices => _byCategory(
    WeddingVendorCategory.photography,
  ).map(directoryPhotography).toList();
  List<EntertainmentOptionModel> get entertainmentOptions => const [];
  List<WeddingNotificationModel> get notifications => _notifications;

  Future<List<WeddingVendorListing>> loadDirectory({bool refresh = false}) {
    if (refresh) _directoryLoad = null;
    return _directoryLoad ??= _fetchDirectory();
  }

  Future<List<WeddingVendorListing>> _fetchDirectory() async =>
      _directory = await repository.listSylhetVendors();

  Future<List<WeddingVendorPackage>> loadPackages({bool refresh = false}) {
    if (refresh) _packageLoad = null;
    return _packageLoad ??= _fetchPackages();
  }

  Future<List<WeddingVendorPackage>> _fetchPackages() async =>
      _publishedPackages = await repository.listPackages();

  WeddingWizardProvider({
    this.repository = const WeddingMarketplaceRepository(),
  }) {
    _notifications = [];
    // Create Clean Initial Zero-Event Booking Object
    _booking = WeddingBookingModel(
      weddingId: '',
      brideName: '',
      groomName: '',
      bridePhone: '',
      groomPhone: '',
      weddingDate: DateTime.now().add(const Duration(days: 120)),
      weddingTime: '06:00 PM',
      weddingType: WeddingType.royal,
      expectedGuestCount: 300,
      description: '',
      selectedVenue: null,
      selectedPackage: null,
      selectedDecorations: [],
      selectedCateringPackage: null,
      guestsList: [],
      selectedMediaServices: [],
      selectedEntertainment: [],
      tasksList: _createDefaultTasks(),
      totalPlannedBudget: 0.0,
      paymentHistory: [],
      isConfirmed: false,
    );
  }

  // --- Fetch User Saved Wedding Event From Supabase Database ---
  Future<void> loadUserWeddingFromSupabase(
    String? userId, {
    dynamic ecoProvider,
  }) async {
    if (userId == null || userId.isEmpty) {
      resetForNewUser();
      if (ecoProvider != null) ecoProvider.clearSessionData();
      return;
    }
    if (!SupabaseDatabaseService.isReady) return;

    try {
      final data = await SupabaseDatabaseService.fetchUserWedding(userId);
      if (data != null && data.isNotEmpty) {
        final weddingId =
            data['id'] ??
            'WED-${(100000 + Random().nextInt(899999)).toString()}';

        // Fetch guests for this wedding from Supabase guests table
        final guestRows = await SupabaseDatabaseService.fetchGuestsByWeddingId(
          weddingId,
        );
        final loadedGuests = guestRows.map((json) {
          return WeddingGuestModel(
            id: json['id'] ?? '',
            name: json['name'] ?? 'Guest',
            phone: json['phone'] ?? '',
            email: json['email'] ?? '',
            groupFamily: json['group_family'] ?? 'Friends',
            numberOfGuests: json['number_of_guests'] ?? 1,
            isInvited: json['is_invited'] ?? true,
            rsvpStatus: RSVPStatus.values.firstWhere(
              (e) => e.name == json['rsvp_status'],
              orElse: () => RSVPStatus.pending,
            ),
          );
        }).toList();

        _booking = WeddingBookingModel(
          weddingId: weddingId,
          brideName: data['bride_name'] ?? '',
          groomName: data['groom_name'] ?? '',
          bridePhone: data['bride_phone'] ?? '',
          groomPhone: data['groom_phone'] ?? '',
          weddingDate:
              DateTime.tryParse(data['wedding_date'] ?? '') ??
              DateTime.now().add(const Duration(days: 120)),
          weddingTime: data['wedding_time'] ?? '06:00 PM',
          weddingType: WeddingType.values.firstWhere(
            (e) => e.name == data['wedding_type'],
            orElse: () => WeddingType.royal,
          ),
          expectedGuestCount: data['expected_guest_count'] ?? 300,
          description: data['description'] ?? '',
          bridePhotoUrl: data['bride_photo_url'],
          groomPhotoUrl: data['groom_photo_url'],
          coverPhotoUrl: data['cover_photo_url'],
          selectedVenue: data['venue_name'] != null
              ? VenueModel(
                  id: 'v_supabase',
                  name: data['venue_name'],
                  location: data['venue_location'] ?? '',
                  capacity: 0,
                  rating: 0,
                  price: 0,
                  venueType: VenueType.indoor,
                  facilities: const [],
                  imageUrl: '',
                  description: 'Venue selected via Supabase',
                )
              : null,
          guestsList: loadedGuests, // Real guests from Supabase!
          totalPlannedBudget:
              (data['total_planned_budget'] as num?)?.toDouble() ?? 400000.0,
          isConfirmed: data['is_confirmed'] ?? true,
        );
        try {
          final plan = await repository.loadWeddingManagerPlan(weddingId);
          if (plan != null) _restoreCatalogSelections(plan);
          managerPlanUnavailable = false;
        } catch (error) {
          managerPlanUnavailable = true;
          debugPrint('Could not load saved Wedding Manager selections: $error');
        }
        _currentStep = _booking.requiresDashboardPayment ? 12 : 15;
        notifyListeners();
      } else {
        // Event was deleted in Supabase -> Reset to clean 0-event state!
        resetForNewUser();
      }
    } catch (e) {
      debugPrint('❌ Error loading user wedding: $e');
    }
  }

  void _restoreCatalogSelections(Map<String, dynamic> plan) {
    final choices = (plan['vendor_choices'] as List)
        .cast<Map<String, dynamic>>()
        .map(WeddingVendorListing.fromJson);
    for (final vendor in choices) {
      switch (vendor.category) {
        case WeddingVendorCategory.venue:
          _booking.selectedVenue = directoryVenue(vendor);
        case WeddingVendorCategory.catering:
          _booking.selectedCateringPackage = directoryCatering(vendor);
        case WeddingVendorCategory.decoration:
          _booking.selectedDecorations.add(directoryDecoration(vendor));
        case WeddingVendorCategory.photography:
          _booking.selectedMediaServices.add(directoryPhotography(vendor));
      }
    }
    _booking.specialFoodRequirements = plan['food_requirements'] as String;
    _booking.packageOrderId = plan['package_order_id'] as String?;
    _booking.requiresDashboardPayment = plan['payment_required_at'] != null;
    if (plan['package_snapshot'] case final Map<String, dynamic> snapshot) {
      final package = WeddingVendorPackage.fromJson(snapshot);
      _booking.selectedPackage = marketplaceOption(package);
      if (package.templateKey != null && package.venue != null) {
        _booking.selectedVenue = packageVenue(package.venue!);
      }
    }
  }

  // --- Reset State For New User Account ---
  void resetForNewUser() {
    _directory = const [];
    _publishedPackages = const [];
    _packageLoad = null;
    _directoryLoad = null;
    _requestId = null;
    _venueBeforePackage = null;
    planError = null;
    managerPlanUnavailable = false;
    _currentStep = 0;
    _booking = WeddingBookingModel(
      weddingId: '',
      brideName: '',
      groomName: '',
      bridePhone: '',
      groomPhone: '',
      weddingDate: DateTime.now().add(const Duration(days: 120)),
      weddingTime: '06:00 PM',
      weddingType: WeddingType.royal,
      expectedGuestCount: 300,
      description: '',
      selectedVenue: null,
      selectedPackage: null,
      selectedDecorations: [],
      selectedCateringPackage: null,
      guestsList: [],
      selectedMediaServices: [],
      selectedEntertainment: [],
      tasksList: _createDefaultTasks(),
      totalPlannedBudget: 0.0,
      paymentHistory: [],
      isConfirmed: false,
    );
    notifyListeners();
  }

  // --- Start New Booking Creation Wizard ---
  void startNewBookingWizard() {
    _packageLoad = null;
    _directoryLoad = null;
    _requestId = null;
    _venueBeforePackage = null;
    planError = null;
    managerPlanUnavailable = false;
    _currentStep = 1;
    final freshEventId = _newWeddingId();
    _booking = WeddingBookingModel(
      weddingId: freshEventId,
      brideName: '',
      groomName: '',
      bridePhone: '',
      groomPhone: '',
      weddingDate: DateTime.now().add(const Duration(days: 120)),
      weddingTime: '06:00 PM',
      weddingType: WeddingType.royal,
      expectedGuestCount: 300,
      description: 'Our special dream wedding celebration.',
      selectedVenue: null,
      selectedPackage: null,
      selectedDecorations: [],
      selectedCateringPackage: null,
      guestsList: [],
      selectedMediaServices: [],
      selectedEntertainment: [],
      tasksList: _createDefaultTasks(),
      totalPlannedBudget: 0,
      paymentHistory: [],
      isConfirmed: false,
    );
    notifyListeners();
  }

  List<WeddingTaskModel> _createDefaultTasks() {
    return [
      WeddingTaskModel(
        id: 't1',
        title: 'Select Wedding Venue',
        dueDate: DateTime.now().subtract(const Duration(days: 20)),
        priority: TaskPriority.high,
        status: TaskStatus.pending,
      ),
      WeddingTaskModel(
        id: 't2',
        title: 'Book Stage & Floral Decoration',
        dueDate: DateTime.now().subtract(const Duration(days: 10)),
        priority: TaskPriority.high,
        status: TaskStatus.pending,
      ),
      WeddingTaskModel(
        id: 't3',
        title: 'Book Catering Menu',
        dueDate: DateTime.now().subtract(const Duration(days: 5)),
        priority: TaskPriority.high,
        status: TaskStatus.pending,
      ),
      WeddingTaskModel(
        id: 't4',
        title: 'Book Photographer & Videographer',
        dueDate: DateTime.now(),
        priority: TaskPriority.medium,
        status: TaskStatus.pending,
      ),
      WeddingTaskModel(
        id: 't5',
        title: 'Prepare Guest List',
        dueDate: DateTime.now().add(const Duration(days: 10)),
        priority: TaskPriority.medium,
        status: TaskStatus.inProgress,
      ),
      WeddingTaskModel(
        id: 't6',
        title: 'Send Digital Invitations',
        dueDate: DateTime.now().add(const Duration(days: 20)),
        priority: TaskPriority.medium,
        status: TaskStatus.pending,
      ),
      WeddingTaskModel(
        id: 't7',
        title: 'Select Wedding Dress & Jewelry',
        dueDate: DateTime.now().add(const Duration(days: 30)),
        priority: TaskPriority.high,
        status: TaskStatus.pending,
      ),
      WeddingTaskModel(
        id: 't8',
        title: 'Book Makeup Artist & Hair Stylist',
        dueDate: DateTime.now().add(const Duration(days: 40)),
        priority: TaskPriority.medium,
        status: TaskStatus.pending,
      ),
      WeddingTaskModel(
        id: 't9',
        title: 'Arrange Transportation & Cars',
        dueDate: DateTime.now().add(const Duration(days: 50)),
        priority: TaskPriority.low,
        status: TaskStatus.pending,
      ),
      WeddingTaskModel(
        id: 't10',
        title: 'Final Venue Check & Audio Trial',
        dueDate: DateTime.now().add(const Duration(days: 110)),
        priority: TaskPriority.high,
        status: TaskStatus.pending,
      ),
    ];
  }

  // --- Navigation & Wizard Step Control ---
  void setStep(int step) {
    _currentStep = step;
    notifyListeners();
  }

  void nextStep() {
    _currentStep++;
    notifyListeners();
  }

  void previousStep() {
    if (_currentStep > 0) {
      _currentStep = _currentStep == 11 && usesCompletePackage
          ? 3
          : _currentStep - 1;
      notifyListeners();
    }
  }

  // --- Step 2: Couple & Wedding Information ---
  void updateWeddingDetails({
    required String brideName,
    required String groomName,
    required String bridePhone,
    required String groomPhone,
    required DateTime weddingDate,
    required String weddingTime,
    required WeddingType weddingType,
    required int expectedGuestCount,
    required String description,
  }) {
    _booking.brideName = brideName;
    _booking.groomName = groomName;
    _booking.bridePhone = bridePhone;
    _booking.groomPhone = groomPhone;
    if (_booking.packageOrderId == null) _booking.weddingDate = weddingDate;
    _booking.weddingTime = weddingTime;
    _booking.weddingType = weddingType;
    _booking.expectedGuestCount = expectedGuestCount;
    _booking.description = description;
    notifyListeners();
  }

  // --- Step 3: Venue Selection ---
  void selectVenue(VenueModel venue) {
    if (usesCompletePackage && _booking.packageOrderId != null) return;
    if (usesCompletePackage && _booking.packageOrderId == null) {
      selectPackage(null);
    }
    _booking.selectedVenue = venue;
    notifyListeners();
  }

  // --- Step 4: Package Selection ---
  void selectPackage(WeddingPackageModel? pkg) {
    if (_booking.packageOrderId != null || _booking.requiresDashboardPayment) {
      return;
    }
    if (_booking.selectedPackage?.id != pkg?.id) _requestId = null;
    if (_booking.selectedVenue?.id == 'package-venue') {
      _booking.selectedVenue = _venueBeforePackage;
    }
    _booking.selectedPackage = pkg;
    if (pkg?.marketplacePackage case final package?) {
      if (package.venue case final venue?) {
        _venueBeforePackage = _booking.selectedVenue;
        _booking.selectedVenue = packageVenue(venue);
      }
    }
    notifyListeners();
  }

  void chooseDirectoryVendor(WeddingVendorListing listing) {
    switch (listing.category) {
      case WeddingVendorCategory.venue:
        selectVenue(directoryVenue(listing));
        return;
      case WeddingVendorCategory.catering:
        _booking.selectedCateringPackage = directoryCatering(listing);
      case WeddingVendorCategory.decoration:
        _booking.selectedDecorations = [directoryDecoration(listing)];
      case WeddingVendorCategory.photography:
        _booking.selectedMediaServices = [directoryPhotography(listing)];
    }
    notifyListeners();
  }

  void clearDirectoryVendor(WeddingVendorCategory category) {
    switch (category) {
      case WeddingVendorCategory.venue:
        _booking.selectedVenue = null;
      case WeddingVendorCategory.catering:
        _booking.selectedCateringPackage = null;
      case WeddingVendorCategory.decoration:
        _booking.selectedDecorations = [];
      case WeddingVendorCategory.photography:
        _booking.selectedMediaServices = [];
    }
    notifyListeners();
  }

  void toggleDecoration(DecorationItemModel item) {
    final index = _booking.selectedDecorations.indexWhere(
      (d) => d.id == item.id,
    );
    if (index != -1) {
      _booking.selectedDecorations.removeAt(index);
    } else {
      _booking.selectedDecorations.add(item);
    }
    notifyListeners();
  }

  // --- Step 6: Catering Selection ---
  void selectCateringPackage(
    CateringItemModel? catering,
    int guestsCount,
    String specialReq,
  ) {
    _booking.selectedCateringPackage = catering;
    _booking.expectedGuestCount = guestsCount;
    _booking.specialFoodRequirements = specialReq;
    notifyListeners();
  }

  // --- Step 7: Guest Management ---
  void addGuest(WeddingGuestModel guest) {
    _booking.guestsList.add(guest);
    if (_booking.isConfirmed) {
      SupabaseDatabaseService.submitGuestRSVP(
        weddingId: _booking.weddingId,
        name: guest.name,
        phone: guest.phone,
        status: guest.rsvpStatus,
        attendeesCount: guest.numberOfGuests,
        mealPref: 'Regular',
        specialRequest: '',
      );
    }
    notifyListeners();
  }

  void updateGuest(WeddingGuestModel guest) {
    final idx = _booking.guestsList.indexWhere((g) => g.id == guest.id);
    if (idx != -1) {
      _booking.guestsList[idx] = guest;
      SupabaseDatabaseService.updateGuestRSVPStatus(guest.id, guest.rsvpStatus);
      notifyListeners();
    }
  }

  void deleteGuest(String id) {
    _booking.guestsList.removeWhere((g) => g.id == id);
    SupabaseDatabaseService.deleteGuest(id);
    notifyListeners();
  }

  // --- Step 8: Media & Photography Selection ---
  void addMediaService(PhotographyServiceModel service) {
    _booking.selectedMediaServices.add(service);
    notifyListeners();
  }

  void updateMediaService(PhotographyServiceModel service) {
    final idx = _booking.selectedMediaServices.indexWhere(
      (s) => s.id == service.id,
    );
    if (idx != -1) {
      _booking.selectedMediaServices[idx] = service;
      notifyListeners();
    }
  }

  void deleteMediaService(String id) {
    _booking.selectedMediaServices.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  void toggleMediaService(PhotographyServiceModel service) {
    final idx = _booking.selectedMediaServices.indexWhere(
      (s) => s.id == service.id,
    );
    if (idx != -1) {
      _booking.selectedMediaServices.removeAt(idx);
    } else {
      _booking.selectedMediaServices.add(service);
    }
    notifyListeners();
  }

  // --- Step 9: Entertainment Selection ---
  void toggleEntertainmentOption(EntertainmentOptionModel option) {
    final idx = _booking.selectedEntertainment.indexWhere(
      (e) => e.id == option.id,
    );
    if (idx != -1) {
      _booking.selectedEntertainment.removeAt(idx);
    } else {
      _booking.selectedEntertainment.add(option);
    }
    notifyListeners();
  }

  // --- Step 10: Task List Management ---
  void toggleTaskStatus(String id) {
    final idx = _booking.tasksList.indexWhere((t) => t.id == id);
    if (idx != -1) {
      if (_booking.tasksList[idx].status == TaskStatus.completed) {
        _booking.tasksList[idx].status = TaskStatus.pending;
      } else {
        _booking.tasksList[idx].status = TaskStatus.completed;
      }
      notifyListeners();
    }
  }

  void addTask(WeddingTaskModel task) {
    _booking.tasksList.add(task);
    notifyListeners();
  }

  void deleteTask(String id) {
    _booking.tasksList.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  // --- Step 11: Budget Management ---
  void setTotalPlannedBudget(double budget) {
    if (!budget.isFinite || budget < 0 || budget > 9999999999.99) return;
    _booking.totalPlannedBudget = budget;
    planError = null;
    notifyListeners();
  }

  // --- Step 12: Invitation Design ---
  void updateInvitationDesign(InvitationTheme theme, String font) {
    _booking.invitationTheme = theme;
    _booking.fontStyle = font;
    notifyListeners();
  }

  // --- Step 13: Payment Recording ---
  void addPaymentRecord(PaymentRecordModel payment) {
    _booking.paymentHistory.insert(0, payment);

    // Sync to Supabase Database Realtime Table
    SupabaseDatabaseService.insertPaymentRecord(payment);

    notifyListeners();
  }

  // --- Photo Uploading via Phone Gallery ---
  Future<void> pickBridePhoto() async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        _booking.bridePhotoUrl = image.path;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> pickGroomPhoto() async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        _booking.groomPhotoUrl = image.path;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> pickCoverPhoto() async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        _booking.coverPhotoUrl = image.path;
        notifyListeners();
      }
    } catch (_) {}
  }

  // --- Step 14 & 15: Final Confirmation ---
  String _newWeddingId() =>
      'WED-${const Uuid().v4().replaceAll('-', '').substring(0, 12).toUpperCase()}';

  Future<void> confirmWeddingBooking() =>
      _commitWeddingBooking(requirePayment: false);

  Future<void> startWeddingPayment() =>
      _commitWeddingBooking(requirePayment: true);

  Future<void> _commitWeddingBooking({required bool requirePayment}) async {
    if (savingPlan) return;
    final active = _booking;
    if (active.isOverBudget) {
      planError = 'Change your selections or budget limit before saving.';
      notifyListeners();
      return;
    }
    if (active.weddingId.isEmpty) active.weddingId = _newWeddingId();
    savingPlan = true;
    planError = null;
    notifyListeners();
    try {
      if (marketplacePackage != null) _requestId ??= const Uuid().v4();
      final orderId = requirePayment
          ? await repository.startWeddingManagerPayment(
              active,
              requestId: _requestId,
            )
          : await repository.saveWeddingManagerPlan(
              active,
              requestId: _requestId,
            );
      if (!identical(active, _booking)) return;
      active.packageOrderId = orderId;
      active.isConfirmed = true;
      if (requirePayment) active.requiresDashboardPayment = true;
      _currentStep = requirePayment ? 12 : 14;
    } catch (error) {
      if (identical(active, _booking)) {
        planError = error is PostgrestException && error.code == 'P0001'
            ? error.message
            : 'Could not save your wedding plan. Your selections are still here. Try saving again.';
      }
    } finally {
      savingPlan = false;
      notifyListeners();
    }
  }

  // --- Cancel and Delete Active Wedding Event ---
  Future<void> cancelAndDeleteWedding() async {
    final deletedId = _booking.weddingId;
    resetForNewUser();

    if (SupabaseDatabaseService.isReady) {
      await SupabaseDatabaseService.deleteWedding(deletedId);
    }

    notifyListeners();
  }
}
