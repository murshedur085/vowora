import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/studio_theme.dart';
import '../../providers/wedding_wizard_provider.dart';
import '../../routes/app_routes.dart';
import '../wedding_ecosystem/wedding_client_request_screen.dart';
import 'wedding_budget_status.dart';

class WeddingConfirmationStepView extends StatelessWidget {
  const WeddingConfirmationStepView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<WeddingWizardProvider>(context);
    final booking = provider.booking;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 10),
          // Celebration Icon
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: StudioTheme.weddingAccent.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: StudioTheme.weddingAccent, width: 2.0),
            ),
            child: const Icon(
              Icons.celebration_rounded,
              color: StudioTheme.weddingAccent,
              size: 54,
            ),
          ),
          const SizedBox(height: 20),

          Text(
            '🎉 Wedding Successfully Planned!',
            textAlign: TextAlign.center,
            style: GoogleFonts.playfairDisplay(
              color: StudioTheme.weddingInk,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            booking.packageOrderId == null
                ? 'Your wedding plan has been saved. Contact your selected businesses for quotes and availability.'
                : 'Your package request was sent. Track it here while the vendor reviews it.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              color: StudioTheme.weddingAccent,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),

          // Confirmation Ticket / Receipt Box
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: StudioTheme.weddingTint,
              borderRadius: BorderRadius.circular(StudioTheme.cardRadius),
              border: Border.all(color: StudioTheme.weddingAccent, width: 1.5),
            ),
            child: Column(
              children: [
                Text(
                  'WEDDING ID',
                  style: GoogleFonts.plusJakartaSans(
                    color: StudioTheme.weddingMuted,
                    fontSize: 10,
                    letterSpacing: 2.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  booking.weddingId,
                  style: GoogleFonts.playfairDisplay(
                    color: StudioTheme.weddingAccent,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Divider(color: StudioTheme.weddingBorder),
                const SizedBox(height: 12),

                _buildTicketRow(
                  'Couple',
                  '${booking.brideName} & ${booking.groomName}',
                ),
                _buildTicketRow(
                  'Wedding Date',
                  DateFormat('MMM dd, yyyy').format(booking.weddingDate),
                ),
                _buildTicketRow(
                  'Venue',
                  booking.selectedVenue?.name ?? 'Choose later',
                ),
                _buildTicketRow(
                  'Expected Guests',
                  '${booking.expectedGuestCount} Guests',
                ),
                _buildTicketRow(
                  'Package',
                  booking.selectedPackage?.name ?? 'Individual vendors',
                ),
                _buildTicketRow(
                  'Estimated total',
                  weddingBdt(booking.totalEstimatedCost),
                ),
                _buildTicketRow(
                  'Status',
                  booking.packageOrderId == null
                      ? 'Plan saved'
                      : 'Package requested',
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          if (booking.packageOrderId case final requestId?) ...[
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => WeddingClientRequestScreen(
                    requestId: requestId,
                    repository: provider.repository,
                  ),
                ),
              ),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Track package request'),
            ),
            const SizedBox(height: 10),
          ],

          // Buttons
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.weddingDashboard,
                  (route) => route.isFirst,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: StudioTheme.weddingAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(StudioTheme.cardRadius),
                ),
              ),
              child: Text(
                'Go to Wedding Dashboard',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    provider.setStep(13); // View Details Summary
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: StudioTheme.weddingInk,
                    side: const BorderSide(color: StudioTheme.weddingMuted),
                  ),
                  icon: const Icon(Icons.receipt_long_rounded, size: 16),
                  label: const Text('View Details'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Wedding Booking Link Copied! 🔗'),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: StudioTheme.weddingInk,
                    side: const BorderSide(color: StudioTheme.weddingAccent),
                  ),
                  icon: const Icon(
                    Icons.share_rounded,
                    size: 16,
                    color: StudioTheme.weddingAccent,
                  ),
                  label: const Text('Share Wedding'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTicketRow(String label, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                color: StudioTheme.weddingMuted,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              val,
              textAlign: TextAlign.end,
              style: GoogleFonts.plusJakartaSans(
                color: StudioTheme.weddingInk,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
