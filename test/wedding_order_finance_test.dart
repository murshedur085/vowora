import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vowora/models/wedding_account_role.dart';
import 'package:vowora/models/wedding_marketplace.dart';
import 'package:vowora/routes/app_routes.dart';
import 'package:vowora/screens/wedding_ecosystem/wedding_admin_workspace.dart';
import 'package:vowora/screens/wedding_ecosystem/wedding_order_finance_screen.dart';
import 'package:vowora/screens/wedding_module/main_wedding_dashboard_view.dart';
import 'package:vowora/screens/wedding_module/wedding_dashboard_access.dart';
import 'package:vowora/screens/wedding_module/wedding_manager_payment_flow.dart';
import 'package:vowora/providers/wedding_wizard_provider.dart';
import 'package:vowora/services/wedding_marketplace_repository.dart';
import 'package:vowora/services/wedding_order_finance_repository.dart';
import 'package:vowora/services/wedding_workspace_repository.dart';

class TestFinance extends WeddingOrderFinanceRepository {
  WeddingAccountRole role = WeddingAccountRole.client;
  String? paymentReference;
  String method = 'bank_transfer';
  String? submittedMethod;
  bool verified = false;
  bool halfAdvance = false;
  num paymentAmount = 0;
  num payout = 0;

  @override
  Future<WeddingOrderFinance> load(String orderId) async {
    final paid = verified ? paymentAmount : 0;
    final client = role == WeddingAccountRole.client;
    return WeddingOrderFinance.fromJson({
      'total': 1000,
      'verified': paid,
      'balance': 1000 - paid,
      'advance': paid == 0 ? 500 : null,
      'method': client ? method : null,
      'instructions': client ? 'Test merchant instructions' : null,
      'commission_bps': client ? null : 1000,
      'commission': client ? null : paid * .1,
      'vendor_due': client ? null : paid * .9 - payout,
      'vendor_paid': client ? null : payout,
      'payments': [
        if (paymentReference != null && role != WeddingAccountRole.vendor)
          {
            'id': 'payment',
            'method': submittedMethod,
            'reference': paymentReference,
            'amount': paymentAmount,
            'status': verified ? 'verified' : 'pending',
            'submitted_at': '2026-01-20T00:00:00Z',
          },
      ],
      'payouts': [
        if (payout > 0 && !client)
          {
            'amount': payout,
            'reference': 'OUT-123',
            'recorded_at': '2026-01-20T00:00:00Z',
          },
      ],
    });
  }

  @override
  Future<void> submit({
    required String requestId,
    required String orderId,
    required bool advance,
    required num amount,
    required String method,
    required String reference,
  }) async {
    halfAdvance = advance;
    paymentAmount = amount;
    paymentReference = reference;
    submittedMethod = method;
  }

  @override
  Future<void> review({
    required String paymentId,
    required bool approve,
    required String reason,
  }) async {
    expect(paymentId, 'payment');
    verified = approve;
  }

  @override
  Future<void> recordPayout({
    required String requestId,
    required String orderId,
    required num amount,
    required String reference,
  }) async {
    expect(reference, 'OUT-123');
    payout = amount;
  }
}

class _PaymentPlanRepository extends WeddingMarketplaceRepository {
  const _PaymentPlanRepository(this.finance, this.order);

  final TestFinance finance;
  final WeddingPackageOrder order;

  @override
  Future<({WeddingPackageOrder? order, bool dashboardUnlocked})>
  loadManagerPayment(String weddingId) async => (
    order: order,
    dashboardUnlocked:
        finance.verified && finance.paymentAmount >= order.price / 2,
  );
}

class _AdminPaymentRepository extends WeddingWorkspaceRepository {
  const _AdminPaymentRepository(this.finance);

  final TestFinance finance;

  @override
  Future<Map<String, dynamic>> admin(String section, {int offset = 0}) async =>
      section == 'overview'
      ? const {}
      : {
          'rows': [
            if (section == 'payments' && finance.paymentReference != null)
              {
                'id': 'payment',
                'status': finance.verified ? 'verified' : 'pending',
                'amount': finance.paymentAmount,
                'reference': finance.paymentReference,
                'method': finance.submittedMethod,
                'title': 'Signature Celebration',
                'client': 'Client',
                'vendor': 'Vendor',
              },
          ],
        };
}

void main() {
  testWidgets(
    'Wedding checkout keeps the dashboard open and Admin sees the selected demo method',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final finance = TestFinance()..method = 'bkash_demo';
      final order = WeddingPackageOrder(
        id: 'order',
        clientName: 'Client',
        businessName: 'Vendor',
        packageTitle: 'Signature Celebration',
        packageDescription: 'Wedding services',
        price: 1000,
        eventDate: DateTime(2027, 1, 25),
        notes: '',
        confirmedAt: DateTime(2026, 12, 26),
      );
      final planner = WeddingWizardProvider(
        repository: _PaymentPlanRepository(finance, order),
      )..startNewBookingWizard();
      planner.booking.requiresDashboardPayment = true;
      planner.booking.isConfirmed = true;
      addTearDown(planner.dispose);
      Future<void> show(Widget home) async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          ChangeNotifierProvider<WeddingWizardProvider>.value(
            value: planner,
            child: MaterialApp(
              home: home,
              routes: {
                AppRoutes.weddingDashboard: (_) =>
                    const WeddingDashboardAccess(),
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final checkout = Scaffold(
        body: WeddingManagerPaymentFlow(financeRepository: finance),
      );
      await show(checkout);
      expect(find.textContaining('50% Half Advance'), findsOneWidget);
      expect(find.textContaining('100% Full Payment'), findsOneWidget);
      await tester.tap(find.textContaining('100% Full Payment'));
      await tester.pumpAndSettle();
      expect(find.text('Card'), findsOneWidget);
      expect(find.text('Net Banking'), findsOneWidget);
      expect(find.text('Mobile Banking'), findsOneWidget);
      expect(find.text('bKash'), findsOneWidget);
      expect(find.text('Nagad'), findsOneWidget);
      expect(find.text('Rocket'), findsOneWidget);
      await tester.tap(find.text('Card'));
      await tester.pumpAndSettle();
      expect(find.text('Rocket'), findsNothing);
      await tester.tap(find.text('Mobile Banking'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Rocket'));
      await tester.tap(find.text('Rocket'));
      await tester.pumpAndSettle();
      String? copied;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = call.arguments['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final copy = find.byTooltip('Copy recipient number');
      await tester.ensureVisible(copy);
      await tester.tap(copy);
      await tester.pumpAndSettle();
      expect(copied, '00000000003');
      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(find.byType(TextFormField), 'DEMO-FULL-123');
      await tester.tap(find.text('Submit for verification'));
      await tester.pumpAndSettle();
      expect(finance.paymentAmount, 1000);
      expect(finance.halfAdvance, isFalse);
      expect(finance.submittedMethod, 'rocket_demo');
      expect(find.text('Open Wedding Dashboard'), findsOneWidget);
      expect(find.textContaining('verification is pending'), findsOneWidget);

      await show(const WeddingDashboardAccess());
      expect(find.byType(MainWeddingDashboardView), findsOneWidget);
      for (final tab in [
        'Overview',
        'Management',
        'Photography',
        'Guests',
        'Budget',
        'Payments',
      ]) {
        expect(
          find.descendant(
            of: find.byType(BottomNavigationBar),
            matching: find.text(tab),
          ),
          findsOneWidget,
        );
      }

      await show(
        WeddingAdminWorkspace(
          onSignOut: () {},
          repository: _AdminPaymentRepository(finance),
          finance: finance,
        ),
      );
      await tester.tap(find.widgetWithText(Tab, 'Payments'));
      await tester.pumpAndSettle();
      expect(find.text('Rocket (Demo) · DEMO-FULL-123'), findsOneWidget);
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve payment'));
      await tester.pumpAndSettle();
      expect(finance.verified, isTrue);

      await show(checkout);
      expect(find.text('Payment complete.'), findsOneWidget);
      await tester.tap(find.text('Open Wedding Dashboard'));
      await tester.pumpAndSettle();
      expect(find.byType(MainWeddingDashboardView), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('demo card and bank send payment references without card data', (
    tester,
  ) async {
    final finance = TestFinance()..method = 'bkash_demo';
    final quote = await finance.load('order');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showWeddingPaymentReferenceDialog(
                context,
                repository: finance,
                finance: quote,
                orderId: 'order',
                advance: true,
              ),
              child: const Text('Payment'),
            ),
          ),
        ),
      ),
    );

    Future<void> tapText(String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tapText('Payment');
    await tapText('Card');
    await tapText('Pay (Demo)');
    expect(finance.paymentReference, isNull);
    expect(find.text('Enter 3 digits.'), findsOneWidget);
    for (final (index, value) in [
      (0, '4242 4242 4242 4242'),
      (1, '12/50'),
      (2, '123'),
    ]) {
      final field = find.byType(TextFormField).at(index);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }
    await tapText('Pay (Demo)');
    expect(finance.paymentAmount, 500);
    expect(finance.submittedMethod, 'card_demo');
    expect(finance.paymentReference, startsWith('DEMO-CARD-'));
    expect(finance.paymentReference, isNot(contains('4242 4242')));

    await tapText('Payment');
    await tapText('Net Banking');
    await tapText('Select a bank');
    expect(find.text('Sonali Bank'), findsOneWidget);
    await tapText('Islami Bank Bangladesh');
    final transaction = find.byType(TextFormField).last;
    await tester.ensureVisible(transaction);
    await tester.enterText(transaction, 'DEMO-ISLAMI-001');
    await tapText('Submit for verification');
    expect(finance.paymentReference, 'DEMO-ISLAMI-001');
    expect(finance.submittedMethod, 'islami_bank_demo');
  });

  testWidgets(
    'client submits half, admin verifies and records payout, vendor sees settlement',
    (tester) async {
      final repository = TestFinance();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      Future<void> show(WeddingAccountRole role) async {
        repository.role = role;
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          MaterialApp(
            home: WeddingOrderFinanceScreen(
              role: role,
              repository: repository,
              order: WeddingPackageOrder(
                id: 'order',
                clientName: 'Client',
                businessName: 'Sylhet Studio',
                packageTitle: 'Wedding Photos',
                packageDescription: 'Photography',
                price: 1000,
                eventDate: DateTime(2026, 1, 21),
                notes: '',
                confirmedAt: DateTime(2026, 1, 15),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(WeddingAccountRole.client);
      await tester.tap(find.text('Pay order balance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('50% Half Advance'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'TRX-123');
      await tester.tap(find.text('Submit for verification'));
      await tester.pumpAndSettle();
      expect(repository.halfAdvance, isTrue);
      expect(repository.paymentAmount, 500);
      expect(
        find.text('Your payment is awaiting Admin verification.'),
        findsOneWidget,
      );

      await show(WeddingAccountRole.admin);
      await tester.tap(find.text('Verify'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify payment').last);
      await tester.pumpAndSettle();
      expect(repository.verified, isTrue);
      final payoutAction = find.text('Record vendor payout');
      await tester.ensureVisible(payoutAction);
      await tester.tap(payoutAction);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'OUT-123');
      await tester.tap(find.text('Save payout record'));
      await tester.pumpAndSettle();
      expect(repository.payout, 450);

      await show(WeddingAccountRole.vendor);
      expect(find.text('Vendor Settlement'), findsOneWidget);
      expect(find.text('OUT-123'), findsOneWidget);
      expect(find.textContaining('TRX-123'), findsNothing);
      expect(find.text('Record vendor payout'), findsNothing);
    },
  );
}
