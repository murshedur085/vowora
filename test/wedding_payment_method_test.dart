import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vowora/core/theme/studio_theme.dart';
import 'package:vowora/core/theme/vowora_theme.dart';
import 'package:vowora/models/wedding_booking_model.dart';
import 'package:vowora/providers/wedding_wizard_provider.dart';
import 'package:vowora/screens/wedding_module/main_wedding_dashboard_view.dart';
import 'package:vowora/screens/wedding_module/payment_step_view.dart';
import 'package:vowora/widgets/vowora_payment_gateway_sheet.dart';
import 'package:vowora/widgets/wedding_payment_method_picker.dart';

void main() {
  testWidgets(
    'full and half plans share the same selected color and retain their amounts',
    (tester) async {
      tester.view.physicalSize = const Size(320, 650);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      PaymentRecordModel? record;
      await tester.pumpWidget(
        MaterialApp(
          theme: VoworaTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => VoworaPaymentGatewaySheet.show(
                  context,
                  payableAmount: 12000,
                  serviceTitle: 'Wedding Package & Services Settlement',
                  weddingId: 'WED-FIX',
                  onPaymentCompleted: (value) => record = value,
                ),
                child: const Text('Open sheet'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open sheet'));
      await tester.pumpAndSettle();

      final half = find.widgetWithText(
        WeddingPaymentOption,
        '50% Half Advance',
      );
      final full = find.widgetWithText(WeddingPaymentOption, 'Full Payment');
      Color? fill(Finder option) => tester
          .widget<Material>(
            find.descendant(of: option, matching: find.byType(Material)).first,
          )
          .color;

      expect(tester.widget<WeddingPaymentOption>(half).selected, isTrue);
      expect(fill(half), StudioTheme.weddingTint);
      await tester.tap(full);
      await tester.pumpAndSettle();
      expect(tester.widget<WeddingPaymentOption>(full).selected, isTrue);
      expect(fill(full), StudioTheme.weddingTint);
      expect(fill(half), StudioTheme.weddingSurface);
      final fullAction = find.text('Pay ৳12000');
      await tester.ensureVisible(fullAction);
      expect(fullAction.hitTestable(), findsOneWidget);
      await tester.ensureVisible(half);
      await tester.tap(half);
      await tester.pumpAndSettle();
      expect(fill(half), StudioTheme.weddingTint);
      expect(fill(full), StudioTheme.weddingSurface);

      final halfAction = find.text('Pay ৳6000');
      await tester.ensureVisible(halfAction);
      await tester.tap(halfAction);
      await tester.pumpAndSettle();
      expect(record?.amount, 6000);
      expect(record?.paymentType, '50% Advance (Half Payment)');
      expect(record?.paymentMethod, 'bKash');
    },
  );

  for (final dashboard in [false, true]) {
    testWidgets(
      'the bordered method section opens Card directly (dashboard: $dashboard)',
      (tester) async {
        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) {
              final provider = WeddingWizardProvider();
              provider.booking.isConfirmed = true;
              return provider;
            },
            child: MaterialApp(
              theme: StudioTheme.light(wedding: true),
              home: dashboard
                  ? const MainWeddingDashboardView()
                  : const Scaffold(body: PaymentStepView()),
            ),
          ),
        );

        if (dashboard) {
          await tester.tap(
            find.descendant(
              of: find.byType(BottomNavigationBar),
              matching: find.text('Payments'),
            ),
          );
          await tester.pump();
        }
        final card = find.descendant(
          of: find.byType(WeddingPaymentMethodPicker),
          matching: find.text('Card'),
        );
        await tester.ensureVisible(card);
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(find.text('Card details'), findsOneWidget);
        expect(
          tester
              .widget<WeddingPaymentMethodPicker>(
                find.descendant(
                  of: find.byType(VoworaPaymentGatewaySheet),
                  matching: find.byType(WeddingPaymentMethodPicker),
                ),
              )
              .selected,
          WeddingPaymentCategory.card,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
