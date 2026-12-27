import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vowora/models/wedding_booking_model.dart';
import 'package:vowora/models/wedding_manager_catalog.dart';
import 'package:vowora/models/wedding_marketplace.dart';
import 'package:vowora/models/wedding_manager_step.dart';
import 'package:vowora/models/wedding_vendor_listing.dart';
import 'package:vowora/providers/wedding_wizard_provider.dart';
import 'package:vowora/screens/wedding_ecosystem/wedding_marketplace_screen.dart';
import 'package:vowora/screens/wedding_module/wedding_wizard_host_screen.dart';
import 'package:vowora/services/wedding_marketplace_repository.dart';

class MemoryMarketplace extends WeddingMarketplaceRepository {
  final packages = <WeddingVendorPackage>[];
  final orders = <WeddingPackageOrder>[];
  final directory = <WeddingVendorListing>[];
  WeddingBookingModel? savedPlan;

  @override
  Future<String?> startWeddingManagerPayment(
    WeddingBookingModel booking, {
    required String? requestId,
  }) => saveWeddingManagerPlan(booking, requestId: requestId);

  @override
  Future<({WeddingPackageOrder? order, bool dashboardUnlocked})>
  loadManagerPayment(String weddingId) async =>
      (order: orders.firstOrNull, dashboardUnlocked: false);

  @override
  Future<String?> saveWeddingManagerPlan(
    WeddingBookingModel booking, {
    required String? requestId,
  }) async {
    savedPlan = booking;
    final package = booking.selectedPackage?.marketplacePackage;
    if (requestId != null && package != null) {
      await placeOrder(
        requestId: requestId,
        package: package,
        eventDate: booking.weddingDate,
        notes: '',
      );
    }
    return requestId;
  }

  @override
  Future<List<WeddingVendorListing>> listSylhetVendors() async => directory;

  @override
  Future<List<WeddingVendorPackage>> listPackages({
    bool vendor = false,
  }) async => packages.where((package) => vendor || package.published).toList();

  @override
  Future<List<WeddingVendorPackage>> listAdminPackages() async => packages;

  @override
  Future<List<WeddingPackageOrder>> listOrders({
    bool confirmedOnly = false,
  }) async =>
      orders.where((order) => !confirmedOnly || order.isConfirmed).toList();

  @override
  Future<void> savePackage(WeddingVendorPackage package) async {
    packages.removeWhere((item) => item.id == package.id);
    packages.add(
      WeddingVendorPackage(
        id: package.id,
        businessName: package.businessName,
        title: package.title,
        description: package.description,
        price: package.price,
        published: package.published,
        version: package.version + 1,
        templateKey: package.templateKey,
        venue: package.venue,
        serviceProviders: package.serviceProviders,
      ),
    );
  }

  @override
  Future<void> placeOrder({
    required String requestId,
    required WeddingVendorPackage package,
    required DateTime eventDate,
    required String notes,
  }) async {
    orders.add(
      WeddingPackageOrder(
        id: requestId,
        clientName: 'Wedding Client',
        businessName: package.businessName,
        packageTitle: package.title,
        packageDescription: package.description,
        price: package.price,
        eventDate: eventDate,
        notes: notes,
        confirmedAt: null,
        venue: package.venue,
        serviceProviders: package.serviceProviders,
      ),
    );
  }

  @override
  Future<void> confirmOrder(String orderId) async {
    final existing = orders.singleWhere((order) => order.id == orderId);
    orders[orders.indexOf(existing)] = WeddingPackageOrder(
      id: existing.id,
      clientName: existing.clientName,
      businessName: existing.businessName,
      packageTitle: existing.packageTitle,
      packageDescription: existing.packageDescription,
      price: existing.price,
      eventDate: existing.eventDate,
      notes: existing.notes,
      confirmedAt: DateTime.now(),
      venue: existing.venue,
      serviceProviders: existing.serviceProviders,
    );
  }
}

void main() {
  testWidgets('published low-tier package fits the limit and reaches Vendor', (
    tester,
  ) async {
    final market = MemoryMarketplace()
      ..packages.add(
        const WeddingVendorPackage(
          id: 'classic',
          businessName: 'Sylhet Weddings',
          title: 'Garden Essentials',
          description: 'Complete wedding package',
          price: 85000,
          published: true,
          version: 1,
          templateKey: 'essentials',
        ),
      );
    final planner = WeddingWizardProvider(repository: market)
      ..startNewBookingWizard()
      ..setTotalPlannedBudget(85000)
      ..setStep(3);
    addTearDown(planner.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ChangeNotifierProvider<WeddingWizardProvider>.value(
        value: planner,
        child: const MaterialApp(home: WeddingWizardHostScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Medium'));
    await tester.pumpAndSettle();
    expect(find.text('No medium-tier packages yet'), findsOneWidget);
    expect(find.text('View all published packages'), findsOneWidget);
    expect(find.text('Select package'), findsNothing);
    market.packages.addAll(
      [
        ('signature', 'Signature Celebration', 295000),
        ('grand', 'Grand Reception', 450000),
      ].map(
        (offer) => WeddingVendorPackage(
          id: offer.$1,
          businessName: 'Sylhet Weddings',
          title: offer.$2,
          description: 'Complete wedding package',
          price: offer.$3,
          published: true,
          version: 1,
          templateKey: offer.$1,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Refresh published packages'));
    await tester.pumpAndSettle();
    expect(find.text('Signature Celebration'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'High'));
    await tester.pumpAndSettle();
    expect(find.text('Grand Reception'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Low'));
    await tester.pumpAndSettle();
    expect(find.text('Estimated wedding total'), findsOneWidget);
    final editGuests = find.text('Edit guest count');
    await tester.ensureVisible(editGuests);
    await tester.pumpAndSettle();
    await tester.tap(editGuests);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '100');
    await tester.tap(find.text('Update guests'));
    await tester.pumpAndSettle();
    expect(planner.booking.expectedGuestCount, 100);
    final select = find.text('Select package');
    await tester.ensureVisible(select);
    await tester.pumpAndSettle();
    await tester.tap(select);
    await tester.pumpAndSettle();
    expect(find.text('Complete wedding package'), findsOneWidget);
    expect(planner.booking.totalEstimatedCost, 85000);
    final unselect = find.text('Unselect package');
    await tester.ensureVisible(unselect);
    await tester.pumpAndSettle();
    await tester.tap(unselect);
    await tester.pumpAndSettle();
    expect(planner.marketplacePackage, isNull);
    expect(find.text('Continue with individual vendors'), findsOneWidget);
    await tester.tap(find.text('Continue with individual vendors'));
    await tester.pumpAndSettle();
    expect(planner.currentStep, 4);
    planner.setStep(3);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Low'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(select);
    await tester.pumpAndSettle();
    await tester.tap(select);
    await tester.pumpAndSettle();
    final continuePackage = find.text('Continue');
    await tester.ensureVisible(continuePackage);
    await tester.pumpAndSettle();
    await tester.tap(continuePackage);
    await tester.pumpAndSettle();
    expect(planner.currentStep, 11);
    final payment = find.text('Continue to Payment');
    await tester.ensureVisible(payment);
    await tester.pumpAndSettle();
    await tester.tap(payment);
    await tester.pumpAndSettle();
    expect(planner.currentStep, 12);
    final submit = find.text('Send package request');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(planner.booking.packageOrderId, market.orders.single.id);
    expect(find.textContaining('Awaiting vendor confirmation'), findsOneWidget);
    expect(find.text('Open Wedding Dashboard'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        home: WeddingMarketplaceScreen(
          vendor: true,
          openOrders: true,
          repository: market,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Garden Essentials'), findsOneWidget);
    await tester.tap(find.text('Confirm order'));
    await tester.pumpAndSettle();
    expect(market.orders.single.isConfirmed, isTrue);
  });

  test('budget counts a bundle once and adds only uncovered services', () {
    final booking = WeddingBookingModel(
      expectedGuestCount: 50,
      totalPlannedBudget: 85000,
      selectedCateringPackage: CateringItemModel(
        id: 'lunch',
        packageName: 'Lunch',
        perPersonPrice: 500,
        appetizers: [],
        mainCourse: [],
        riceDishes: [],
        meatDishes: [],
        fishDishes: [],
        vegetables: [],
        desserts: [],
        drinks: [],
      ),
      selectedDecorations: [
        DecorationItemModel(
          id: 'stage',
          name: 'Stage',
          category: 'Wedding',
          themeName: 'Classic',
          description: '',
          price: 30000,
          imageUrl: '',
        ),
      ],
      selectedMediaServices: [
        PhotographyServiceModel(
          id: 'photos',
          title: 'Photography',
          price: 13000,
          duration: '',
        ),
      ],
    );
    const classic = WeddingVendorPackage(
      id: 'classic',
      businessName: 'Sylhet Weddings',
      title: 'Classic',
      description: 'Recommended package',
      price: 85000,
      published: true,
      version: 1,
      templateKey: 'essentials',
    );
    const partial = WeddingVendorPackage(
      id: 'partial',
      businessName: 'Sylhet Weddings',
      title: 'Stage package',
      description: 'Decor and photography',
      price: 50000,
      published: true,
      version: 1,
      budgetTier: WeddingPackageBudgetTier.medium,
      includedCategories: {
        WeddingVendorCategory.decoration,
        WeddingVendorCategory.photography,
      },
    );
    expect(booking.estimateWithPackage(classic), 85000);
    expect(booking.estimateWithPackage(partial), 75000);
    booking.selectedPackage = marketplaceOption(partial);
    expect(booking.billableCosts.keys, isNot(contains('Decoration')));
    expect(booking.billableCosts.keys, isNot(contains('Photography')));
    expect(booking.budgetDifference(booking.totalEstimatedCost), 10000);
    expect(booking.isOverBudget, isFalse);
    booking.expectedGuestCount = 80;
    expect(booking.totalEstimatedCost, 90000);
    expect(booking.isOverBudget, isTrue);
    booking.totalPlannedBudget = 0;
    expect(booking.isOverBudget, isFalse);
  });

  testWidgets('Wedding Manager selects all four real directory categories', (
    tester,
  ) async {
    final market = MemoryMarketplace()
      ..directory.addAll([
        for (final (category, name) in [
          (WeddingVendorCategory.venue, 'Grand Palace Hotel Sylhet'),
          (WeddingVendorCategory.decoration, 'Trope Events'),
          (WeddingVendorCategory.catering, 'Panorama Rooftop'),
          (WeddingVendorCategory.photography, 'Wedding Tales'),
        ])
          WeddingVendorListing(
            category: category,
            key: category.name,
            name: name,
            location: 'Sylhet',
            description: 'Wedding services',
            phone: '+8801713558866',
            source: Uri.parse('https://example.com/sylhet'),
            sourceType: 'official',
            contactSource: null,
            checkedOn: DateTime(2026, 12, 26),
            price: 1000,
            estimated: category == WeddingVendorCategory.venue,
            priceScope: 'Planning scope',
          ),
      ])
      ..directory.add(
        WeddingVendorListing(
          category: WeddingVendorCategory.catering,
          key: 'catering-family-feast',
          name: 'Panorama Rooftop',
          location: 'Sylhet',
          description: 'Party menu',
          phone: '+8801813474747',
          source: Uri.parse('https://example.com/party-menu'),
          sourceType: 'official',
          contactSource: null,
          checkedOn: DateTime(2026, 12, 26),
          price: 730,
          estimated: false,
          priceScope: 'Per guest',
          offerTitle: 'Premium Family Feast',
          additionalOffering: true,
        ),
      );
    final planner = WeddingWizardProvider(repository: market)
      ..startNewBookingWizard()
      ..setStep(2);
    addTearDown(planner.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ChangeNotifierProvider<WeddingWizardProvider>.value(
        value: planner,
        child: const MaterialApp(home: WeddingWizardHostScreen()),
      ),
    );
    for (final (step, index) in [(2, 0), (4, 1), (5, 2), (7, 3)]) {
      planner.setStep(step);
      await tester.pumpAndSettle();
      expect(find.text(market.directory[index].name), findsOneWidget);
      expect(find.text('Radisson Garden Ballroom'), findsNothing);
      final select = find.text('Select vendor');
      await tester.ensureVisible(select);
      await tester.pumpAndSettle();
      await tester.tap(select);
      await tester.pumpAndSettle();
      expect(find.text('Selected'), findsOneWidget);
      if (step == 5) {
        final option = find.widgetWithText(
          ChoiceChip,
          'Premium Family Feast · ৳730',
        );
        await tester.ensureVisible(option);
        await tester.pumpAndSettle();
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(planner.booking.cateringCost, 219000);
      }
    }
    planner.setStep(10);
    await tester.pumpAndSettle();
    expect(find.text('Cost breakdown'), findsOneWidget);
    planner.setStep(12);
    await tester.pumpAndSettle();
    final save = find.text('Request a quote');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(planner.currentStep, 12);
    expect(find.textContaining('Awaiting the confirmed quote'), findsOneWidget);
    expect(find.text('Open Wedding Dashboard'), findsOneWidget);
    final plan = market.savedPlan!;
    expect(plan.selectedVenue?.name, 'Grand Palace Hotel Sylhet');
    expect(plan.selectedDecorations.single.name, 'Trope Events');
    expect(
      plan.selectedCateringPackage?.packageName,
      'Panorama Rooftop · Premium Family Feast',
    );
    expect(plan.selectedMediaServices.single.title, 'Wedding Tales');
    expect(plan.packageOrderId, isNull);
  });

  testWidgets('a recommended package prefills venue and keeps inclusions', (
    tester,
  ) async {
    final market = MemoryMarketplace()
      ..directory.add(
        WeddingVendorListing(
          category: WeddingVendorCategory.venue,
          name: 'Grand Palace Hotel Sylhet',
          location: 'Jallarpar Road, Sylhet',
          description: 'Reception hall.',
          phone: '+8801713558866',
          source: Uri.parse('https://grandpalacebd.com/'),
          sourceType: 'official',
          contactSource: null,
          checkedOn: DateTime(2026, 12, 26),
          price: 65000,
          estimated: true,
          priceScope: 'Hall budget',
        ),
      );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 680);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: WeddingMarketplaceScreen(
          vendor: true,
          vendorName: 'Sylhet Weddings',
          repository: market,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Use Garden Essentials'), findsOneWidget);
    expect(find.text('Use Signature Celebration'), findsOneWidget);
    expect(find.text('Use Grand Reception'), findsOneWidget);
    await tester.tap(find.text('Use Garden Essentials'));
    await tester.pumpAndSettle();
    Future<void> goTo(WeddingManagerStep step) async {
      final dropdown = find.byType(DropdownButton<WeddingManagerStep>);
      while (tester
              .widget<DropdownButton<WeddingManagerStep>>(dropdown)
              .value !=
          step) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
    }

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose a Sylhet venue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grand Palace Hotel Sylhet').last);
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    expect(
      tester.widget<TextFormField>(fields.first).controller?.text,
      'Grand Palace Hotel Sylhet',
    );
    expect(find.text('Jallarpar Road, Sylhet'), findsOneWidget);
    expect(find.text('+8801713558866'), findsOneWidget);
    expect(find.text('Package name'), findsNothing);
    await goTo(WeddingManagerStep.summary);
    await tester.tap(find.text('Save draft'));
    await tester.pumpAndSettle();
    final draft = market.packages.single;
    expect(draft.templateKey, 'essentials');
    expect(draft.businessName, 'Sylhet Weddings');
    expect(draft.price, 165000);
    expect(draft.published, isFalse);
    expect(draft.description, contains('Classic Bangladeshi buffet'));
    expect(draft.venue!.phone, '+8801713558866');
    expect(await market.listPackages(), isEmpty);
    expect((await market.listAdminPackages()).single, draft);

    final edit = find.text('Edit package');
    await tester.ensureVisible(edit);
    await tester.pumpAndSettle();
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await goTo(WeddingManagerStep.budget);
    await tester.enterText(fields, '175000');
    await goTo(WeddingManagerStep.summary);
    final publish = find.byType(SwitchListTile);
    await tester.ensureVisible(publish);
    await tester.pumpAndSettle();
    await tester.tap(publish);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(market.packages.single.price, 175000);
    expect(market.packages.single.description, draft.description);
    expect(market.packages.single.published, isTrue);

    final signature = find.text('Use Signature Celebration');
    await tester.ensureVisible(signature);
    await tester.pumpAndSettle();
    await tester.tap(signature);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review package'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(
          'Grand Palace Hotel Sylhet · Jallarpar Road, Sylhet',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Save draft'), findsOneWidget);
    expect(market.packages.length, 1);
  });

  testWidgets('directory filters services and labels estimates separately', (
    tester,
  ) async {
    final market = MemoryMarketplace();
    final day = DateTime(2026, 12, 26);
    market.directory.addAll([
      WeddingVendorListing(
        category: WeddingVendorCategory.venue,
        name: 'Example Hall',
        location: 'Sylhet',
        description: 'Wedding reception hall.',
        phone: '+8801710000000',
        source: Uri.parse('https://example.com/hall'),
        sourceType: 'official',
        contactSource: null,
        checkedOn: day,
        price: 45000,
        estimated: true,
        priceScope: 'Hall budget for one event',
      ),
      WeddingVendorListing(
        category: WeddingVendorCategory.catering,
        name: 'Example Caterer',
        location: 'Sylhet',
        description: 'Wedding menus.',
        phone: '+8801710000001',
        source: Uri.parse('https://example.com/menu'),
        sourceType: 'official',
        contactSource: null,
        checkedOn: day,
        price: 920,
        estimated: false,
        priceScope: 'Per guest',
      ),
    ]);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(home: WeddingMarketplaceScreen(repository: market)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Directory'));
    await tester.pumpAndSettle();
    expect(find.text('Example Hall'), findsOneWidget);
    expect(find.textContaining('Planning estimate'), findsOneWidget);
    expect(find.text('Business website'), findsOneWidget);
    expect(find.text('Request booking'), findsNothing);
    await tester.tap(find.text('Catering'));
    await tester.pumpAndSettle();
    expect(find.text('Example Caterer'), findsOneWidget);
    expect(find.textContaining('Published price'), findsOneWidget);
    expect(find.text('Example Hall'), findsNothing);
  });

  testWidgets('publish, edit, request and confirm across Wedding workspaces', (
    tester,
  ) async {
    final market = MemoryMarketplace();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    Future<void> show(Widget page) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pumpAndSettle();
    }

    await show(WeddingMarketplaceScreen(vendor: true, repository: market));
    await tester.ensureVisible(find.text('New package'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New package'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Sylhet Studio');
    await tester.enterText(fields.at(1), 'Wedding Photos');
    await tester.enterText(fields.at(2), 'Eight hours of photography');
    await tester.enterText(fields.at(3), '30000');
    await tester.tap(find.text('Publish package'));
    await tester.pumpAndSettle();
    expect(market.packages.single.published, isTrue);

    await tester.ensureVisible(find.text('Edit package'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit package'));
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(3), '32000');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(market.packages.single.price, 32000);

    await show(WeddingMarketplaceScreen(repository: market));
    await tester.tap(find.text('My Orders'));
    await tester.pumpAndSettle();
    expect(find.text('No orders yet.'), findsOneWidget);
    await tester.tap(find.text('Packages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Request booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose event date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Evening ceremony');
    await tester.tap(find.text('Send booking request'));
    await tester.pumpAndSettle();
    expect(find.text('Awaiting vendor confirmation'), findsOneWidget);
    expect(market.orders.single.price, 32000);

    final admin = Scaffold(
      body: WeddingOrdersSection(admin: true, repository: market),
    );
    await show(admin);
    expect(
      find.text('No vendors have confirmed an order yet.'),
      findsOneWidget,
    );

    await show(WeddingMarketplaceScreen(vendor: true, repository: market));
    await tester.tap(find.text('Incoming Orders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm order'));
    await tester.pumpAndSettle();
    expect(market.orders.single.isConfirmed, isTrue);
    expect(find.text('Confirm order'), findsNothing);

    await show(admin);
    expect(find.text('Wedding Photos'), findsOneWidget);
    expect(find.textContaining('Vendor confirmed'), findsOneWidget);
  });
}
