import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/studio_theme.dart';
import '../../models/wedding_booking_model.dart';
import '../../providers/wedding_wizard_provider.dart';

String weddingBdt(num amount) => NumberFormat.currency(
  locale: 'en',
  symbol: '৳',
  decimalDigits: amount.roundToDouble() == amount ? 0 : 2,
).format(amount);

String weddingBudgetImpact(WeddingBookingModel booking, double estimate) {
  if (!booking.hasBudgetLimit) return 'Set a budget limit to compare';
  final difference = booking.budgetDifference(estimate);
  if (difference == 0) return 'At your budget limit';
  return difference < 0
      ? '${weddingBdt(-difference)} over budget'
      : '${weddingBdt(difference)} under budget';
}

class WeddingBudgetStatus extends StatelessWidget {
  const WeddingBudgetStatus({
    super.key,
    required this.provider,
    this.editable = true,
  });

  final WeddingWizardProvider provider;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    final booking = provider.booking;
    final estimate = booking.totalEstimatedCost;
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: StudioTheme.card(
        fill: StudioTheme.weddingTint,
        outline: StudioTheme.weddingBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _BudgetAmount(
                title: 'Estimated total',
                value: weddingBdt(estimate),
              ),
              _BudgetAmount(
                title: 'Budget limit',
                value: booking.hasBudgetLimit
                    ? weddingBdt(booking.totalPlannedBudget)
                    : 'Not set',
              ),
            ],
          ),
          if (booking.hasBudgetLimit) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: (estimate / booking.totalPlannedBudget).clamp(0.0, 1.0),
              color: booking.isOverBudget
                  ? colors.error
                  : StudioTheme.weddingAccent,
              semanticsLabel: 'Budget used',
            ),
            const SizedBox(height: 6),
            Text(
              weddingBudgetImpact(booking, estimate),
              style: TextStyle(
                color: booking.isOverBudget ? colors.error : colors.onSurface,
              ),
            ),
          ],
          if (editable)
            TextButton.icon(
              onPressed: () async {
                final limit = await showDialog<double>(
                  context: context,
                  builder: (_) =>
                      _BudgetEditor(initial: booking.totalPlannedBudget),
                );
                if (limit != null && context.mounted) {
                  provider.setTotalPlannedBudget(limit);
                }
              },
              icon: const Icon(Icons.tune_outlined),
              label: Text(
                booking.hasBudgetLimit ? 'Edit budget' : 'Set budget',
              ),
            ),
        ],
      ),
    );
  }
}

class _BudgetAmount extends StatelessWidget {
  const _BudgetAmount({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: StudioTheme.body(StudioTheme.weddingMuted, size: 12)),
      Text(value, style: StudioTheme.heading(StudioTheme.weddingInk, size: 19)),
    ],
  );
}

class _BudgetEditor extends StatefulWidget {
  const _BudgetEditor({required this.initial});

  final double initial;

  @override
  State<_BudgetEditor> createState() => _BudgetEditorState();
}

class _BudgetEditorState extends State<_BudgetEditor> {
  final _form = GlobalKey<FormState>();
  late final _controller = TextEditingController(
    text: widget.initial == 0
        ? ''
        : widget.initial.toStringAsFixed(
            widget.initial.roundToDouble() == widget.initial ? 0 : 2,
          ),
  );

  String get _amount => _controller.text.trim().replaceAll(',', '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Set your wedding budget'),
    scrollable: true,
    content: Form(
      key: _form,
      child: TextFormField(
        autofocus: true,
        controller: _controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'Budget limit (BDT)',
          hintText: '85,000',
        ),
        validator: (_) =>
            RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(_amount) &&
                double.parse(_amount) > 0
            ? null
            : 'Enter a positive amount in BDT.',
      ),
    ),
    actions: [
      if (widget.initial > 0)
        TextButton(
          onPressed: () => Navigator.pop(context, 0.0),
          child: const Text('Clear limit'),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, double.parse(_amount));
          }
        },
        child: const Text('Save budget'),
      ),
    ],
  );
}
