import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/studio_theme.dart';
import '../../providers/wedding_wizard_provider.dart';
import '../../widgets/vowora_payment_gateway_sheet.dart';
import '../../widgets/wedding_payment_method_picker.dart';
import '../wedding_ecosystem/wedding_client_request_screen.dart';
import 'wedding_manager_payment_flow.dart';

class PaymentStepView extends StatelessWidget {
  const PaymentStepView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<WeddingWizardProvider>(context);
    final booking = provider.booking;
    if (!booking.isConfirmed || booking.requiresDashboardPayment) {
      return const WeddingManagerPaymentFlow();
    }
    if (booking.packageOrderId case final requestId?) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          OutlinedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => WeddingClientRequestScreen(
                  requestId: requestId,
                  repository: provider.repository,
                ),
              ),
            ),
            child: const Text('Open wedding request'),
          ),
        ],
      );
    }
    final payments = booking.paymentHistory;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Step 12: Payment & Receipts 💳',
            style: GoogleFonts.playfairDisplay(
              color: StudioTheme.weddingInk,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Record advance payments & view official booking invoices.',
            style: GoogleFonts.plusJakartaSans(
              color: StudioTheme.weddingAccent,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),

          // Payment Overview Cards
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: StudioTheme.weddingTint,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: StudioTheme.weddingAccent.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Estimated Cost:',
                      style: GoogleFonts.plusJakartaSans(
                        color: StudioTheme.weddingMuted,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '৳${booking.totalEstimatedCost.toStringAsFixed(0)}',
                      style: GoogleFonts.playfairDisplay(
                        color: StudioTheme.weddingInk,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Paid So Far:',
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF367257),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '৳${booking.totalPaidAmount.toStringAsFixed(0)}',
                      style: GoogleFonts.playfairDisplay(
                        color: const Color(0xFF367257),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Divider(color: StudioTheme.weddingBorder),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Remaining Balance:',
                      style: GoogleFonts.plusJakartaSans(
                        color: StudioTheme.weddingAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '৳${booking.remainingBalance.toStringAsFixed(0)}',
                      style: GoogleFonts.playfairDisplay(
                        color: StudioTheme.weddingAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          WeddingPaymentMethodPicker(
            onSelected: (category) => _showAddPaymentModal(
              context,
              provider,
              initialCategory: category,
            ),
          ),
          const SizedBox(height: 18),

          Text(
            'Payment History',
            style: StudioTheme.heading(StudioTheme.weddingInk, size: 16),
          ),
          const SizedBox(height: 12),

          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: payments.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final pay = payments[index];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: StudioTheme.weddingTint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: StudioTheme.weddingBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pay.serviceName,
                            style: GoogleFonts.plusJakartaSans(
                              color: StudioTheme.weddingInk,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '${DateFormat('MMM dd, yyyy').format(pay.date)} • ${pay.paymentMethod}',
                            style: GoogleFonts.plusJakartaSans(
                              color: StudioTheme.weddingMuted,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '৳${pay.amount.toStringAsFixed(0)}',
                      style: GoogleFonts.playfairDisplay(
                        color: const Color(0xFF367257),
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                provider.setStep(13); // Continue to Summary
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: StudioTheme.weddingAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(StudioTheme.cardRadius),
                ),
              ),
              child: Text(
                'Continue to Summary',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddPaymentModal(
    BuildContext context,
    WeddingWizardProvider provider, {
    WeddingPaymentCategory initialCategory =
        WeddingPaymentCategory.mobileBanking,
  }) {
    final booking = provider.booking;
    VoworaPaymentGatewaySheet.show(
      context,
      payableAmount: booking.remainingBalance,
      serviceTitle: 'Wedding Package & Services Settlement',
      weddingId: booking.weddingId,
      initialCategory: initialCategory,
      onPaymentCompleted: (record) {
        provider.addPaymentRecord(record);
      },
    );
  }
}
