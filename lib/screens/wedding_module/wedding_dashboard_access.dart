import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/supabase_service.dart';
import '../../providers/wedding_wizard_provider.dart';
import '../../routes/app_routes.dart';
import 'main_wedding_dashboard_view.dart';

class WeddingDashboardAccess extends StatelessWidget {
  const WeddingDashboardAccess({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeddingWizardProvider>();
    final booking = provider.booking;

    if (provider.managerPlanUnavailable) {
      return Scaffold(
        appBar: AppBar(title: const Text('Wedding Dashboard')),
        body: Center(
          child: TextButton(
            onPressed: () => provider.loadUserWeddingFromSupabase(
              SupabaseService.currentUser?.id,
            ),
            child: const Text('Could not check access. Try again.'),
          ),
        ),
      );
    }

    if (booking.isConfirmed) {
      return const MainWeddingDashboardView();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Wedding Dashboard')),
      body: Center(
        child: FilledButton(
          onPressed: () =>
              Navigator.pushReplacementNamed(context, AppRoutes.weddingManager),
          child: const Text('Open Wedding Manager'),
        ),
      ),
    );
  }
}
