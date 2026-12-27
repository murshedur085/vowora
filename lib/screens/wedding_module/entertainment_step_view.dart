import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/studio_theme.dart';
import '../../providers/wedding_wizard_provider.dart';
import 'package_selection_step_view.dart';

class EntertainmentStepView extends StatelessWidget {
  const EntertainmentStepView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeddingWizardProvider>();
    final included = weddingPackageEntertainment(provider.marketplacePackage);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Step 8: Entertainment',
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 23),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.music_note_outlined),
            title: Text(
              included ?? 'No verified entertainment providers listed yet',
            ),
            subtitle: included == null
                ? null
                : const Text('Included in your selected package'),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () => provider.setStep(9),
          child: Text(included == null ? 'Choose later' : 'Continue'),
        ),
      ],
    );
  }
}
