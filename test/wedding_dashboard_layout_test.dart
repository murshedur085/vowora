import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vowora/core/theme/studio_theme.dart';
import 'package:vowora/providers/wedding_wizard_provider.dart';
import 'package:vowora/routes/app_routes.dart';
import 'package:vowora/screens/wedding_module/main_wedding_dashboard_view.dart';

void main() {
  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(1200, 900),
  ]) {
    testWidgets(
      'compact dashboard keeps management actions available at $size',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final provider = WeddingWizardProvider();
        addTearDown(provider.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: provider,
            child: MaterialApp(
              theme: StudioTheme.light(wedding: true),
              home: const MainWeddingDashboardView(),
              routes: {
                AppRoutes.weddingPhotographyGallery: (_) =>
                    const Scaffold(body: Text('Gallery destination')),
              },
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Wedding countdown'), findsOneWidget);
        expect(find.text('Wedding planning progress'), findsOneWidget);
        expect(find.text('Total Budget'), findsOneWidget);
        expect(find.text('Quick actions'), findsNothing);
        expect(tester.getTopLeft(find.text('At a glance')).dy, lessThan(370));

        final navigation = find.byType(BottomNavigationBar);
        await tester.tap(
          find.descendant(of: navigation, matching: find.text('Management')),
        );
        await tester.pump();
        expect(find.text('Venue & services'), findsOneWidget);
        expect(find.text('Planning'), findsOneWidget);
        expect(find.text('Payments & Receipts'), findsNothing);
        await tester.tap(
          find.descendant(of: navigation, matching: find.text('Photography')),
        );
        await tester.pump();
        final gallery = find.text('Open Google Drive Gallery 📸');
        await tester.ensureVisible(gallery);
        await tester.tap(gallery);
        await tester.pumpAndSettle();
        expect(find.text('Gallery destination'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
