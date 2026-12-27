import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/studio_theme.dart';
import '../../providers/wedding_wizard_provider.dart';
import 'wedding_budget_status.dart';

class BudgetStepView extends StatelessWidget {
  const BudgetStepView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeddingWizardProvider>();
    final booking = provider.booking;
    final costs = booking.billableCosts.entries.where((line) => line.value > 0);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Step 10: Wedding Budget',
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 23),
        ),
        const SizedBox(height: 14),
        WeddingBudgetStatus(provider: provider),
        const SizedBox(height: 18),
        Text(
          'Cost breakdown',
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 18),
        ),
        if (costs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Choose a vendor or a package to add a cost.'),
          ),
        for (final cost in costs)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(cost.key),
            subtitle: cost.key == 'Catering'
                ? Text(
                    '${booking.expectedGuestCount} guests × ${weddingBdt(booking.selectedCateringPackage!.perPersonPrice)}',
                  )
                : null,
            trailing: Text(weddingBdt(cost.value)),
          ),
        if (provider.marketplacePackage != null)
          const Text(
            'Services included in the package appear under its total.',
          ),
        if (booking.totalPaidAmount > 0)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Recorded payments'),
            trailing: Text(weddingBdt(booking.totalPaidAmount)),
          ),
        if (booking.isOverBudget)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Change your selections or budget limit before submitting the plan.',
            ),
          ),
        const SizedBox(height: 18),
        ElevatedButton(
          onPressed: () => provider.setStep(11),
          child: const Text('Continue to Invitation'),
        ),
      ],
    );
  }
}
