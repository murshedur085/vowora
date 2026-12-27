import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/studio_theme.dart';
import '../../models/wedding_marketplace.dart';
import '../../providers/wedding_wizard_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/wedding_order_finance_repository.dart';
import '../wedding_ecosystem/wedding_order_finance_screen.dart';
import 'wedding_budget_status.dart';

class WeddingManagerPaymentFlow extends StatelessWidget {
  const WeddingManagerPaymentFlow({
    super.key,
    this.inDashboard = false,
    this.financeRepository = const WeddingOrderFinanceRepository(),
  });

  final bool inDashboard;
  final WeddingOrderFinanceRepository financeRepository;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeddingWizardProvider>();
    final booking = provider.booking;
    if (booking.requiresDashboardPayment) {
      return _RequestedPayment(
        key: ValueKey(booking.weddingId),
        provider: provider,
        inDashboard: inDashboard,
        financeRepository: financeRepository,
      );
    }

    final package = provider.marketplacePackage;
    return _PaymentPage(
      summary: _CheckoutSummary(
        title: package?.title ?? 'Individual Wedding Plan',
        amount: booking.totalEstimatedCost,
        amountLabel: 'Estimated total',
      ),
      children: [
        _PaymentNotice(
          icon: Icons.receipt_long_outlined,
          title: 'Review your request',
          message: package == null
              ? 'Admin prepares your quote and assigns a Vendor to confirm it.'
              : 'Your Vendor must confirm the order before you can pay.',
        ),
        if (provider.planError case final error?)
          _PaymentNotice(
            icon: Icons.error_outline,
            title: 'Request could not be saved',
            message: error,
            attention: true,
          ),
        FilledButton.icon(
          onPressed: provider.savingPlan ? null : provider.startWeddingPayment,
          icon: const Icon(Icons.arrow_forward_rounded, size: 19),
          label: Text(
            provider.savingPlan
                ? 'Sending request…'
                : package == null
                ? 'Request a quote'
                : 'Send package request',
          ),
        ),
      ],
    );
  }
}

typedef _PaymentDetails = ({
  WeddingPackageOrder? order,
  WeddingOrderFinance? finance,
});

class _RequestedPayment extends StatefulWidget {
  const _RequestedPayment({
    super.key,
    required this.provider,
    required this.inDashboard,
    required this.financeRepository,
  });

  final WeddingWizardProvider provider;
  final bool inDashboard;
  final WeddingOrderFinanceRepository financeRepository;

  @override
  State<_RequestedPayment> createState() => _RequestedPaymentState();
}

class _RequestedPaymentState extends State<_RequestedPayment> {
  late Future<_PaymentDetails> _payment = _load();

  Future<_PaymentDetails> _load() async {
    final status = await widget.provider.repository.loadManagerPayment(
      widget.provider.booking.weddingId,
    );
    final order = status.order;
    return (
      order: order,
      finance: order != null && order.isConfirmed
          ? await widget.financeRepository.load(order.id)
          : null,
    );
  }

  void _refresh() {
    setState(() {
      _payment = _load();
    });
  }

  Future<void> _submit(
    WeddingPackageOrder order,
    WeddingOrderFinance finance, {
    required bool advance,
  }) async {
    final saved = await showWeddingPaymentReferenceDialog(
      context,
      repository: widget.financeRepository,
      finance: finance,
      orderId: order.id,
      advance: advance,
    );
    if (mounted && saved == true) _refresh();
  }

  void _openDashboard() {
    widget.provider.setStep(15);
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.weddingDashboard,
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_PaymentDetails>(
    future: _payment,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      final details = snapshot.data;
      final order = details?.order;
      final finance = details?.finance;
      final pending = finance?.awaitingReview == true;
      final paymentAvailable =
          finance != null &&
          finance.method != null &&
          finance.instructions != null &&
          !pending &&
          finance.balance > 0;
      final status = switch ((details, order, pending, finance?.balance)) {
        (null, _, _, _) => (
          'Status unavailable',
          Icons.info_outline_rounded,
          'Could not load your payment status.',
        ),
        (_, null, _, _) => (
          'Quote requested',
          Icons.receipt_long_outlined,
          'Awaiting the confirmed quote for your individual plan.',
        ),
        (_, WeddingPackageOrder(isConfirmed: false), _, _) => (
          'Awaiting vendor confirmation',
          Icons.schedule_outlined,
          'Payment opens after the Vendor confirms.',
        ),
        (_, _, true, _) => (
          'Under review',
          Icons.hourglass_top_rounded,
          'Payment submitted. Admin verification is pending.',
        ),
        (_, _, _, 0) => (
          'Paid in full',
          Icons.check_circle_outline_rounded,
          'Payment complete.',
        ),
        _ when paymentAvailable && finance.verified > 0 => (
          'Advance approved',
          Icons.check_circle_outline_rounded,
          'You can pay the remaining balance here.',
        ),
        _ when paymentAvailable => (
          'Ready for payment',
          Icons.payments_outlined,
          'Vendor confirmed. Pay a 50% advance or the full amount.',
        ),
        _ => (
          'Payment setup pending',
          Icons.info_outline_rounded,
          'Merchant payment instructions are currently unavailable.',
        ),
      };

      return _PaymentPage(
        summary: details == null
            ? null
            : _CheckoutSummary(
                title: order?.packageTitle ?? 'Individual Wedding Plan',
                vendor: order?.businessName,
                amount:
                    order?.price ?? widget.provider.booking.totalEstimatedCost,
                amountLabel: order == null ? 'Estimated total' : 'Order total',
                finance: finance,
              ),
        children: [
          _PaymentNotice(title: status.$1, icon: status.$2, message: status.$3),
          if (details != null) ...[
            if (finance != null)
              for (final entry in finance.payments.where(
                (payment) => payment.status == 'rejected',
              ))
                _PaymentNotice(
                  title: 'Payment declined',
                  icon: Icons.error_outline,
                  message: entry.rejectionReason ?? entry.reference,
                  attention: true,
                ),
            if (order != null && finance != null && paymentAvailable) ...[
              Text(
                'Choose an amount',
                style: StudioTheme.heading(StudioTheme.weddingInk, size: 18),
              ),
              if (finance.advance case final advance?)
                _PaymentPlanButton(
                  title: '50% Half Advance',
                  detail: 'Pay half now, settle the rest later',
                  amount: advance,
                  icon: Icons.pie_chart_outline_rounded,
                  onPressed: () => _submit(order, finance, advance: true),
                ),
              _PaymentPlanButton(
                title: finance.verified == 0
                    ? '100% Full Payment'
                    : 'Pay remaining balance',
                detail: 'Settle the order in one payment',
                amount: finance.balance,
                icon: Icons.payments_outlined,
                onPressed: () => _submit(order, finance, advance: false),
              ),
            ],
          ],
          if (!widget.inDashboard)
            FilledButton(
              onPressed: _openDashboard,
              child: const Text('Open Wedding Dashboard'),
            ),
          if (finance?.balance != 0)
            TextButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh payment status'),
            ),
        ],
      );
    },
  );
}

class _PaymentPage extends StatelessWidget {
  const _PaymentPage({this.summary, required this.children});

  final Widget? summary;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: StudioTheme.weddingCanvas,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final actions = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: children,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    Text(
                      'Payment & Confirmation',
                      style: StudioTheme.heading(
                        StudioTheme.weddingInk,
                        size: 29,
                      ),
                    ),
                    if (summary != null && constraints.maxWidth >= 720)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 20,
                        children: [
                          Expanded(flex: 3, child: actions),
                          Expanded(flex: 2, child: summary!),
                        ],
                      )
                    else ...[
                      ?summary,
                      actions,
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ],
    ),
  );
}

class _CheckoutSummary extends StatelessWidget {
  const _CheckoutSummary({
    required this.title,
    required this.amount,
    required this.amountLabel,
    this.vendor,
    this.finance,
  });

  final String title;
  final num amount;
  final String amountLabel;
  final String? vendor;
  final WeddingOrderFinance? finance;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [StudioTheme.weddingAccent, StudioTheme.weddingInk],
      ),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              color: StudioTheme.weddingTint,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: StudioTheme.heading(Colors.white, size: 19),
                  ),
                  if (vendor case final business?)
                    Text(
                      business,
                      style: StudioTheme.body(
                        StudioTheme.weddingTint,
                        size: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const Divider(height: 25, color: Colors.white24),
        Text(
          amountLabel,
          style: StudioTheme.body(StudioTheme.weddingTint, size: 12),
        ),
        Text(
          weddingBdt(amount),
          style: StudioTheme.body(
            Colors.white,
            size: 32,
          ).copyWith(height: 1.18, fontWeight: FontWeight.w700),
        ),
        if (finance case final totals?) ...[
          const SizedBox(height: 6),
          _summaryLine('Verified payments', totals.verified),
          _summaryLine('Remaining balance', totals.balance),
        ],
      ],
    ),
  );

  Widget _summaryLine(String label, num value) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: Text(
            label,
            style: StudioTheme.body(StudioTheme.weddingTint, size: 12),
          ),
        ),
        Flexible(
          child: Text(
            weddingBdt(value),
            textAlign: TextAlign.end,
            style: StudioTheme.body(Colors.white, size: 13),
          ),
        ),
      ],
    ),
  );
}

class _PaymentNotice extends StatelessWidget {
  const _PaymentNotice({
    required this.title,
    required this.icon,
    required this.message,
    this.attention = false,
  });

  final String title;
  final IconData icon;
  final String message;
  final bool attention;

  @override
  Widget build(BuildContext context) => Container(
    decoration: StudioTheme.card(
      fill: StudioTheme.weddingTint,
      outline: StudioTheme.weddingBorder,
    ),
    padding: const EdgeInsets.all(14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Icon(
          icon,
          color: attention
              ? Theme.of(context).colorScheme.error
              : StudioTheme.weddingAccent,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                title,
                style: StudioTheme.body(
                  StudioTheme.weddingInk,
                  size: 14,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                message,
                style: StudioTheme.body(StudioTheme.weddingMuted, size: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PaymentPlanButton extends StatelessWidget {
  const _PaymentPlanButton({
    required this.title,
    required this.detail,
    required this.amount,
    required this.icon,
    required this.onPressed,
  });

  final String title;
  final String detail;
  final num amount;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: StudioTheme.weddingSurface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: StudioTheme.weddingBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          spacing: 12,
          children: [
            CircleAvatar(
              backgroundColor: StudioTheme.weddingTint,
              foregroundColor: StudioTheme.weddingAccent,
              child: Icon(icon, size: 20),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    title,
                    style: StudioTheme.body(
                      StudioTheme.weddingInk,
                      size: 14,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    detail,
                    style: StudioTheme.body(StudioTheme.weddingMuted, size: 12),
                  ),
                  Text(
                    weddingBdt(amount),
                    style: StudioTheme.body(
                      StudioTheme.weddingAccent,
                      size: 17,
                    ).copyWith(height: 1.25, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: StudioTheme.weddingAccent,
            ),
          ],
        ),
      ),
    ),
  );
}
