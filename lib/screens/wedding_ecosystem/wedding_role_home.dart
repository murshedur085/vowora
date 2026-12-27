import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/wedding_account_role.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../home/home_dashboard_screen.dart';
import 'wedding_marketplace_screen.dart';
import 'wedding_admin_workspace.dart';

class WeddingRoleHome extends StatelessWidget {
  const WeddingRoleHome({super.key, this.clientHome});

  final Widget? clientHome;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return switch (auth.status) {
      AuthStatus.guest when clientHome == null => const HomeDashboardScreen(),
      AuthStatus.authenticated when auth.userProfile != null => _AccountHome(
        key: ValueKey(auth.userProfile!.id),
        auth: auth,
        userId: auth.userProfile!.id,
        clientHome: clientHome,
      ),
      AuthStatus.mfaPending => const _AuthPrompt(
        message: 'Verify your account to continue.',
        action: 'Verify account',
        route: AppRoutes.mfaChallenge,
      ),
      AuthStatus.unauthenticated || AuthStatus.guest => const _AuthPrompt(
        message: 'Sign in to open your Wedding workspace.',
        action: 'Sign in',
        route: AppRoutes.login,
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _AccountHome extends StatefulWidget {
  const _AccountHome({
    super.key,
    required this.auth,
    required this.userId,
    this.clientHome,
  });

  final AuthProvider auth;
  final String userId;
  final Widget? clientHome;

  @override
  State<_AccountHome> createState() => _AccountHomeState();
}

class _AccountHomeState extends State<_AccountHome> {
  late Future<WeddingAccountRole> _role = widget.auth.loadWeddingAccountRole(
    widget.userId,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WeddingAccountRole>(
      future: _role,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return _Workspace(
            title: 'Wedding',
            children: [
              const Text('Could not load your account role.'),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => setState(() {
                  _role = widget.auth.loadWeddingAccountRole(widget.userId);
                }),
                child: const Text('Try again'),
              ),
            ],
          );
        }
        return switch (snapshot.requireData) {
          WeddingAccountRole.client =>
            widget.clientHome ?? const HomeDashboardScreen(),
          WeddingAccountRole.vendor => const _VendorHome(),
          WeddingAccountRole.admin => WeddingAdminWorkspace(
            onSignOut: () => _signOut(context),
          ),
        };
      },
    );
  }
}

class _VendorHome extends StatelessWidget {
  const _VendorHome();

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().userProfile!;
    return WeddingMarketplaceScreen(
      vendor: true,
      showOverview: true,
      vendorName: profile.fullName,
      onSignOut: () => _signOut(context),
    );
  }
}

class _Workspace extends StatelessWidget {
  const _Workspace({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _signOut(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _signOut(BuildContext context) async {
  await context.read<AuthProvider>().logout();
  if (!context.mounted) return;
  Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
}

class _AuthPrompt extends StatelessWidget {
  const _AuthPrompt({
    required this.message,
    required this.action,
    required this.route,
  });

  final String message;
  final String action;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message),
            TextButton(
              onPressed: () => Navigator.pushReplacementNamed(context, route),
              child: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}
