import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/vowora_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/birthday_provider.dart';
import 'providers/wedding_provider.dart';
import 'providers/wedding_wizard_provider.dart';
import 'providers/wedding_ecosystem_provider.dart';
import 'routes/app_routes.dart';
import 'screens/intro_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The booking screens format dates with the explicit 'en' locale.
  await initializeDateFormatting('en');

  // Safely initialize Supabase auth and postgres services
  await SupabaseService.initialize();

  runApp(const VoworaApp());
}

class VoworaApp extends StatelessWidget {
  const VoworaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const introRoute = '/intro';
    final routes = <String, WidgetBuilder>{
      ...AppRoutes.routes,
      introRoute: (context) => const IntroScreen(),
    };
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => BirthdayProvider()),
        ChangeNotifierProvider(create: (_) => WeddingProvider()),
        ChangeNotifierProvider(create: (_) => WeddingWizardProvider()),
        ChangeNotifierProvider(create: (_) => WeddingEcosystemProvider()),
      ],
      child: MaterialApp(
        title: 'VOWORA - Smart Wedding Planner',
        debugShowCheckedModeBanner: false,
        theme: VoworaTheme.lightTheme,
        initialRoute: introRoute,
        routes: routes,
        onGenerateInitialRoutes: (initialRoute) {
          // Keep the root Splash route from starting behind the animated Intro.
          final name = routes.containsKey(initialRoute)
              ? initialRoute
              : introRoute;
          return [
            MaterialPageRoute<void>(
              settings: RouteSettings(name: name),
              builder: routes[name]!,
            ),
          ];
        },
      ),
    );
  }
}
