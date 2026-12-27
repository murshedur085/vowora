import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/studio_theme.dart';
import '../../providers/wedding_wizard_provider.dart';
import '../../models/wedding_vendor_listing.dart';
import 'wedding_budget_status.dart';

class WeddingSummaryStepView extends StatelessWidget {
  const WeddingSummaryStepView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<WeddingWizardProvider>(context);
    final booking = provider.booking;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Step 13: Wedding Summary 📝',
            style: GoogleFonts.playfairDisplay(
              color: StudioTheme.weddingInk,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Review your wedding plan and selected vendors.',
            style: GoogleFonts.plusJakartaSans(
              color: StudioTheme.weddingAccent,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),

          // Summary Card Container
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: StudioTheme.weddingTint,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: StudioTheme.weddingAccent, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummaryHeader('Couple', () => provider.setStep(1)),
                Text(
                  '${booking.brideName} ❤️ ${booking.groomName}',
                  style: GoogleFonts.playfairDisplay(
                    color: StudioTheme.weddingInk,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Phone: ${booking.bridePhone}',
                  style: GoogleFonts.plusJakartaSans(
                    color: StudioTheme.weddingMuted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 14),

                _buildSummaryHeader(
                  'Date & Schedule',
                  () => provider.setStep(1),
                ),
                Text(
                  '${DateFormat('EEEE, MMMM dd, yyyy').format(booking.weddingDate)} • ${booking.weddingTime}',
                  style: GoogleFonts.plusJakartaSans(
                    color: StudioTheme.weddingAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),

                _buildSummaryHeader(
                  'Selected Venue',
                  () => provider.setStep(2),
                ),
                Text(
                  booking.selectedVenue?.name ?? 'No Venue Selected',
                  style: GoogleFonts.playfairDisplay(
                    color: StudioTheme.weddingInk,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (booking.selectedVenue case final venue?)
                  Text(
                    venue.location,
                    style: GoogleFonts.plusJakartaSans(
                      color: StudioTheme.weddingMuted,
                      fontSize: 11,
                    ),
                  ),
                const SizedBox(height: 14),

                _buildSummaryHeader('Package', () => provider.setStep(3)),
                Text(
                  booking.selectedPackage?.name ?? 'Individual vendor planning',
                ),
                if (provider.marketplacePackage case final package?)
                  Text(package.businessName),
                const SizedBox(height: 14),

                _buildSummaryHeader(
                  'Guest Count & Catering',
                  () => provider.setStep(5),
                ),
                Text(
                  '${booking.expectedGuestCount} Guests • ${booking.selectedCateringPackage?.packageName ?? provider.marketplacePackage?.serviceProviders['catering'] ?? (provider.marketplacePackage?.covers(WeddingVendorCategory.catering) == true ? 'Included in package' : 'Choose later')}',
                  style: GoogleFonts.plusJakartaSans(
                    color: StudioTheme.weddingInk,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),

                _buildSummaryHeader(
                  'Decoration & Theme',
                  () => provider.setStep(4),
                ),
                Text(
                  booking.selectedDecorations.isNotEmpty
                      ? booking.selectedDecorations
                            .map((d) => d.name)
                            .join(', ')
                      : provider
                                .marketplacePackage
                                ?.serviceProviders['decoration'] ??
                            (provider.marketplacePackage?.covers(
                                      WeddingVendorCategory.decoration,
                                    ) ==
                                    true
                                ? 'Included in package'
                                : 'Choose later'),
                  style: GoogleFonts.plusJakartaSans(
                    color: StudioTheme.weddingInk,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),

                _buildSummaryHeader('Photography', () => provider.setStep(7)),
                Text(
                  booking.selectedMediaServices.isNotEmpty
                      ? booking.selectedMediaServices
                            .map((service) => service.title)
                            .join(', ')
                      : provider
                                .marketplacePackage
                                ?.serviceProviders['photography'] ??
                            (provider.marketplacePackage?.covers(
                                      WeddingVendorCategory.photography,
                                    ) ==
                                    true
                                ? 'Included in package'
                                : 'Choose later'),
                  style: GoogleFonts.plusJakartaSans(
                    color: StudioTheme.weddingInk,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          WeddingBudgetStatus(
            provider: provider,
            editable: !provider.savingPlan,
          ),
          if (provider.marketplacePackage case final package?) ...[
            const SizedBox(height: 12),
            Text('Package request amount ${weddingBdt(package.price)}'),
            if (booking.totalEstimatedCost > package.price)
              const Text(
                'The other supplier estimates are part of your plan. The request covers the selected package.',
              ),
          ],
          const SizedBox(height: 14),
          if (provider.planError case final error?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error.startsWith('Could not save your wedding plan.')
                      ? 'Couldn’t save your wedding plan. Your selections are still here. Try saving again.'
                      : error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),

          // Action Buttons: Edit or Confirm Wedding
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: provider.savingPlan
                  ? null
                  : !booking.isConfirmed || booking.requiresDashboardPayment
                  ? () => provider.setStep(12)
                  : provider.confirmWeddingBooking,
              style: ElevatedButton.styleFrom(
                backgroundColor: StudioTheme.weddingAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(27),
                ),
                elevation: 8,
              ),
              child: Text(
                provider.savingPlan
                    ? 'Saving…'
                    : !booking.isConfirmed || booking.requiresDashboardPayment
                    ? 'Continue to Payment'
                    : 'Save wedding plan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader(String title, VoidCallback onEdit) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title.toUpperCase(),
            style: GoogleFonts.plusJakartaSans(
              color: StudioTheme.weddingAccent,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onEdit,
          child: Text(
            'Edit',
            style: GoogleFonts.plusJakartaSans(
              color: StudioTheme.weddingAccent,
              fontSize: 11,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}
