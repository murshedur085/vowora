import 'package:flutter/material.dart';

import '../../models/wedding_manager_step.dart';
import '../../models/wedding_vendor_listing.dart';
import 'wedding_vendor_choice_step.dart';

class DecorationStepView extends StatelessWidget {
  const DecorationStepView({super.key});

  @override
  Widget build(BuildContext context) => const WeddingVendorChoiceStep(
    step: WeddingManagerStep.decoration,
    category: WeddingVendorCategory.decoration,
  );
}
