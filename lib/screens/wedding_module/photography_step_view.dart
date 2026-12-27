import 'package:flutter/material.dart';

import '../../models/wedding_manager_step.dart';
import '../../models/wedding_vendor_listing.dart';
import 'wedding_vendor_choice_step.dart';

class PhotographyStepView extends StatelessWidget {
  const PhotographyStepView({super.key});

  @override
  Widget build(BuildContext context) => const WeddingVendorChoiceStep(
    step: WeddingManagerStep.photography,
    category: WeddingVendorCategory.photography,
  );
}
