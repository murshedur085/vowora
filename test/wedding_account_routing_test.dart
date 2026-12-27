import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowora/models/user_profile.dart';
import 'package:vowora/models/wedding_account_role.dart';
import 'package:vowora/providers/auth_provider.dart';
import 'package:vowora/providers/wedding_ecosystem_provider.dart';
import 'package:vowora/providers/wedding_provider.dart';
import 'package:vowora/providers/wedding_wizard_provider.dart';
import 'package:vowora/routes/app_routes.dart';
import 'package:vowora/screens/home/home_dashboard_screen.dart';
import 'package:vowora/screens/wedding_module/wedding_wizard_host_screen.dart';

class TestAuth extends AuthProvider {
  TestAuth(this.role, {this.failLookup = false});
  final WeddingAccountRole role;
  final bool failLookup;
  AuthStatus state = AuthStatus.unauthenticated;
  int summaryCalls = 0;

  @override
  AuthStatus get status => state;

  @override
  bool get isAuthenticated => state == AuthStatus.authenticated;

  @override
  UserProfile get userProfile => UserProfile(
    id: 'account-test',
    fullName: 'Test Account',
    email: 'test@example.com',
    phone: '',
    location: 'Sylhet',
  );

  @override
  Future<bool> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    state = AuthStatus.authenticated;
    notifyListeners();
    return true;
  }

  @override
  Future<WeddingAccountRole> loadWeddingAccountRole(String userId) async {
    if (failLookup) throw StateError('Unavailable');
    return role;
  }

  @override
  Future<WeddingAccountCounts> loadWeddingAccountCounts() async {
    summaryCalls++;
    return (clients: 2, vendors: 3);
  }
}

Widget app(TestAuth auth, String initialRoute) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>.value(value: auth),
    ChangeNotifierProvider(create: (_) => WeddingWizardProvider()),
    ChangeNotifierProvider(create: (_) => WeddingProvider()),
    ChangeNotifierProvider(create: (_) => WeddingEcosystemProvider()),
  ],
  child: MaterialApp(
    initialRoute: initialRoute,
    onGenerateInitialRoutes: (_) => [
      MaterialPageRoute<void>(builder: AppRoutes.routes[initialRoute]!),
    ],
    routes: AppRoutes.routes,
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the former packages route leads Clients to Wedding Manager', (
    tester,
  ) async {
    final auth = TestAuth(WeddingAccountRole.client)
      ..state = AuthStatus.authenticated;
    addTearDown(auth.dispose);
    await tester.pumpWidget(app(auth, AppRoutes.weddingVendors));
    await tester.pumpAndSettle();
    expect(find.byType(WeddingWizardHostScreen), findsOneWidget);
    expect(find.text('Incoming Orders'), findsNothing);
    expect(find.text('Wedding Marketplace'), findsNothing);
  });

  for (final role in WeddingAccountRole.values) {
    testWidgets('shared Login routes ${role.name} to its own home', (
      tester,
    ) async {
      final auth = TestAuth(role);
      addTearDown(auth.dispose);
      await tester.pumpWidget(app(auth, AppRoutes.login));
      await tester.pump();
      await tester.enterText(
        find.byType(TextFormField).first,
        'test@example.com',
      );
      await tester.enterText(find.byType(TextFormField).last, 'Example123');
      final submit = find.text('Continue');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      expect(
        find.byType(HomeDashboardScreen),
        role == WeddingAccountRole.client ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Vendor Home'),
        role == WeddingAccountRole.vendor ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Admin Panel'),
        role == WeddingAccountRole.admin ? findsOneWidget : findsNothing,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('role lookup failure keeps privileged workspaces closed', (
    tester,
  ) async {
    final auth = TestAuth(WeddingAccountRole.admin, failLookup: true)
      ..state = AuthStatus.authenticated;
    addTearDown(auth.dispose);
    await tester.pumpWidget(app(auth, AppRoutes.serviceProviderDashboard));
    await tester.pumpAndSettle();
    expect(find.text('Could not load your account role.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Admin Panel'), findsNothing);
    expect(auth.summaryCalls, 0);
  });

  testWidgets('public signup offers only Client and Vendor', (tester) async {
    final auth = TestAuth(WeddingAccountRole.client);
    addTearDown(auth.dispose);
    await tester.pumpWidget(app(auth, AppRoutes.signup));
    final picker = find.byType(SegmentedButton<WeddingAccountRole>);
    expect(
      tester
          .widget<SegmentedButton<WeddingAccountRole>>(picker)
          .segments
          .map((segment) => segment.value),
      [WeddingAccountRole.client, WeddingAccountRole.vendor],
    );
    await tester.tap(find.text('Vendor'));
    await tester.pump();
    expect(
      tester.widget<SegmentedButton<WeddingAccountRole>>(picker).selected,
      {WeddingAccountRole.vendor},
    );
  });
}
