import 'package:flutter/material.dart';

import '../../models/wedding_manager_step.dart';
import '../../models/wedding_vendor_listing.dart';
import 'wedding_vendor_choice_step.dart';

class VenueSelectionStepView extends StatelessWidget {
  const VenueSelectionStepView({super.key});

  @override
  Widget build(BuildContext context) => const WeddingVendorChoiceStep(
    step: WeddingManagerStep.venue,
    category: WeddingVendorCategory.venue,
  );
}
