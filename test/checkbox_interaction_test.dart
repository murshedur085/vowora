import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowora/core/theme/studio_theme.dart';
import 'package:vowora/models/birthday/birthday_gift.dart';
import 'package:vowora/models/birthday/birthday_task.dart';
import 'package:vowora/models/wedding_booking_model.dart';
import 'package:vowora/models/wedding_vendor_listing.dart';
import 'package:vowora/services/wedding_marketplace_repository.dart';
import 'package:vowora/providers/birthday_provider.dart';
import 'package:vowora/providers/auth_provider.dart';
import 'package:vowora/providers/wedding_wizard_provider.dart';
import 'package:vowora/screens/auth/signup_screen.dart';
import 'package:vowora/screens/birthday/services/birthday_service.dart';
import 'package:vowora/screens/wedding_module/main_wedding_dashboard_view.dart';

class _DashboardCatalog extends WeddingMarketplaceRepository {
  @override
  Future<List<WeddingVendorListing>> listSylhetVendors() async => [
    WeddingVendorListing(
      category: WeddingVendorCategory.decoration,
      name: 'Sylhet Decor',
      location: 'Sylhet',
      description: 'Wedding stage and entrance styling',
      phone: '+8801710000000',
      source: Uri.parse('https://example.com/decor'),
      sourceType: 'official',
      contactSource: null,
      checkedOn: DateTime(2026, 12, 26),
      price: 30000,
      estimated: true,
      priceScope: 'One event',
    ),
  ];
}

class _DashboardPlanner extends WeddingWizardProvider {
  _DashboardPlanner() : super(repository: _DashboardCatalog());

  @override
  List<EntertainmentOptionModel> get entertainmentOptions => [
    EntertainmentOptionModel(
      id: 'band',
      name: 'Wedding band',
      category: 'Music',
      description: 'Live wedding music',
      price: 10000,
      duration: '2 hours',
      imageUrl: '',
    ),
  ];
}

void main() {
  testWidgets('tapping the signup consent label toggles its checkbox', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(home: SignupScreen()),
      ),
    );
    final label = find.text('I agree to the terms and privacy policy');
    final row = find.widgetWithText(
      CheckboxListTile,
      'I agree to the terms and privacy policy',
    );
    await tester.ensureVisible(label);
    await tester.pump();
    expect(tester.widget<CheckboxListTile>(row).value, isFalse);
    await tester.tap(label);
    await tester.pump();
    expect(tester.widget<CheckboxListTile>(row).value, isTrue);
    await tester.tap(label);
    await tester.pump();
    expect(tester.widget<CheckboxListTile>(row).value, isFalse);
  });

  testWidgets(
    'dashboard selection checks and unchecks without closing either sheet',
    (tester) async {
      final provider = _DashboardPlanner();
      await provider.loadDirectory();
      addTearDown(provider.dispose);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ChangeNotifierProvider<WeddingWizardProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: StudioTheme.light(wedding: true),
            home: const MainWeddingDashboardView(),
          ),
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('Management'),
        ),
      );
      await tester.pump();

      final cases = [
        (tile: 'Decoration Themes', item: provider.decorations.first.name),
        (
          tile: 'Entertainment & Music',
          item: provider.entertainmentOptions.first.name,
        ),
      ];
      for (final option in cases) {
        await tester.ensureVisible(find.text(option.tile));
        await tester.tap(find.text(option.tile));
        await tester.pumpAndSettle();
        final row = find.widgetWithText(CheckboxListTile, option.item);
        final previousValue =
            tester.widget<CheckboxListTile>(row).value == true;
        await tester.tap(
          find.descendant(of: row, matching: find.text(option.item)),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(row).value, !previousValue);
        await tester.tap(
          find.descendant(of: row, matching: find.byType(Checkbox)),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(row).value, previousValue);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'rapid birthday checks notify immediately and persist the final state',
    () async {
      SharedPreferences.setMockInitialValues({});
      final provider = BirthdayProvider();
      addTearDown(provider.dispose);
      await provider.addTask(
        BirthdayTask(id: 'first', eventId: 'event', title: 'First'),
      );
      await provider.addTask(
        BirthdayTask(id: 'second', eventId: 'event', title: 'Second'),
      );
      await provider.addGift(
        BirthdayGift(id: 'gift', eventId: 'event', name: 'Gift'),
      );
      var notifications = 0;
      provider.addListener(() => notifications++);

      final writes = [
        provider.toggleTask('first'),
        provider.toggleTask('second'),
        provider.toggleTask('first'),
        provider.setGiftPurchased('gift', true),
        provider.setGiftPurchased('gift', false),
      ];
      expect(notifications, 5);
      expect(provider.tasks.map((task) => task.isCompleted), [false, true]);
      expect(provider.gifts.single.isPurchased, isFalse);
      await Future.wait(writes);
      expect(
        (await BirthdayService.loadTasks()).map((task) => task.isCompleted),
        [false, true],
      );
      expect((await BirthdayService.loadGifts()).single.isPurchased, isFalse);
    },
  );
}
