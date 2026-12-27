import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/studio_theme.dart';
import '../../providers/wedding_wizard_provider.dart';
import '../../models/wedding_manager_step.dart';

// Step Views
import 'wedding_entry_step_view.dart';
import 'wedding_details_step_view.dart';
import 'venue_selection_step_view.dart';
import 'package:vowora/screens/wedding_module/package_selection_step_view.dart';
import 'decoration_step_view.dart';
import 'catering_step_view.dart';
import 'guest_management_step_view.dart';
import 'photography_step_view.dart';
import 'entertainment_step_view.dart';
import 'checklist_step_view.dart';
import 'budget_step_view.dart';
import 'invitation_step_view.dart';
import 'payment_step_view.dart';
import 'wedding_summary_step_view.dart';
import 'wedding_confirmation_step_view.dart';
import 'wedding_dashboard_access.dart';

class WeddingWizardHostScreen extends StatelessWidget {
  const WeddingWizardHostScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<WeddingWizardProvider>(context);
    final step = provider.currentStep;
    if (step == 15) return const WeddingDashboardAccess();

    Widget currentBody;
    switch (step) {
      case 0:
        currentBody = const WeddingEntryStepView();
        break;
      case 1:
        currentBody = const WeddingDetailsStepView();
        break;
      case 2:
        currentBody = const VenueSelectionStepView();
        break;
      case 3:
        currentBody = const PackageSelectionStepView();
        break;
      case 4:
        currentBody = const DecorationStepView();
        break;
      case 5:
        currentBody = const CateringStepView();
        break;
      case 6:
        currentBody = const GuestManagementStepView();
        break;
      case 7:
        currentBody = const PhotographyStepView();
        break;
      case 8:
        currentBody = const EntertainmentStepView();
        break;
      case 9:
        currentBody = const ChecklistStepView();
        break;
      case 10:
        currentBody = const BudgetStepView();
        break;
      case 11:
        currentBody = const InvitationStepView();
        break;
      case 12:
        currentBody = const PaymentStepView();
        break;
      case 13:
        currentBody = const WeddingSummaryStepView();
        break;
      case 14:
        currentBody = const WeddingConfirmationStepView();
        break;
      default:
        currentBody = const WeddingEntryStepView();
    }

    return Scaffold(
      backgroundColor: StudioTheme.weddingCanvas,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: StudioTheme.weddingCanvas,
        elevation: 0,
        leading: step > 0 && !provider.booking.requiresDashboardPayment
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: StudioTheme.weddingInk,
                ),
                onPressed: provider.savingPlan
                    ? null
                    : () {
                        provider.previousStep();
                      },
              )
            : IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: StudioTheme.weddingInk,
                ),
                onPressed: () => Navigator.pop(context),
              ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wedding Manager',
              style: StudioTheme.heading(StudioTheme.weddingInk, size: 22),
            ),
            if (step > 0 && step < 14)
              Text(
                'Step $step of 13 • ${WeddingManagerStep.values[step - 1].title}',
                style: GoogleFonts.plusJakartaSans(
                  color: StudioTheme.weddingAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
      body: SafeArea(child: currentBody),
    );
  }
}
