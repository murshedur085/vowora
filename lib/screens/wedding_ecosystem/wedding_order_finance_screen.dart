import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/studio_theme.dart';
import '../../models/wedding_account_role.dart';
import '../../models/wedding_marketplace.dart';
import '../../services/wedding_order_finance_repository.dart';
import '../../widgets/wedding_payment_method_picker.dart';

String _money(num amount) =>
    NumberFormat.currency(locale: 'en', symbol: '৳').format(amount);

Future<bool?> showWeddingPaymentReferenceDialog(
  BuildContext context, {
  required WeddingOrderFinanceRepository repository,
  required WeddingOrderFinance finance,
  required String orderId,
  required bool advance,
}) => showDialog<bool>(
  context: context,
  barrierDismissible: false,
  builder: (_) =>
      _paymentDialog(repository, finance, orderId, advance: advance),
);

_FinanceActionDialog _paymentDialog(
  WeddingOrderFinanceRepository repository,
  WeddingOrderFinance finance,
  String orderId, {
  bool? advance,
}) => _FinanceActionDialog(
  title: 'Submit payment reference',
  action: 'Submit for verification',
  paymentQuote: finance,
  fixedAdvance: advance,
  onSave: (input) => repository.submit(
    requestId: input.id,
    orderId: orderId,
    advance: input.advance,
    amount: input.amount!,
    method: input.method!,
    reference: input.reference,
  ),
);

class WeddingOrderFinanceScreen extends StatefulWidget {
  const WeddingOrderFinanceScreen({
    super.key,
    required this.order,
    required this.role,
    this.repository = const WeddingOrderFinanceRepository(),
  });

  final WeddingPackageOrder order;
  final WeddingAccountRole role;
  final WeddingOrderFinanceRepository repository;

  @override
  State<WeddingOrderFinanceScreen> createState() =>
      _WeddingOrderFinanceScreenState();
}

class _WeddingOrderFinanceScreenState extends State<WeddingOrderFinanceScreen> {
  late Future<WeddingOrderFinance> _data = widget.repository.load(
    widget.order.id,
  );

  void _refresh() {
    final next = widget.repository.load(widget.order.id);
    setState(() {
      _data = next;
    });
  }

  Future<void> _open(_FinanceActionDialog dialog, String success) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => dialog,
    );
    if (!mounted) return;
    _refresh();
    if (saved == true) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(success)));
    }
  }

  void _submitPayment(WeddingOrderFinance finance) => _open(
    _paymentDialog(widget.repository, finance, widget.order.id),
    'Payment submitted for Admin verification.',
  );

  void _review(WeddingPaymentEntry payment, {required bool approve}) => _open(
    _FinanceActionDialog(
      title: approve ? 'Verify payment' : 'Reject payment',
      action: approve ? 'Verify payment' : 'Reject payment',
      description: approve
          ? payment.isDemo
                ? 'Verify the simulated ${weddingPaymentMethodLabel(payment.method)} payment reference ${payment.reference}.'
                : 'Check the merchant statement for ${_money(payment.amount)} and reference ${payment.reference} before verifying.'
          : null,
      reject: !approve,
      onSave: (input) => widget.repository.review(
        paymentId: payment.id,
        approve: approve,
        reason: input.reference,
      ),
    ),
    approve ? 'Payment verified.' : 'Payment rejected.',
  );

  void _recordPayout(num due) => _open(
    _FinanceActionDialog(
      title: 'Record vendor payout',
      action: 'Save payout record',
      description:
          'Enter the amount and reference from a completed vendor transfer.',
      payoutLimit: due,
      onSave: (input) => widget.repository.recordPayout(
        requestId: input.id,
        orderId: widget.order.id,
        amount: input.amount!,
        reference: input.reference,
      ),
    ),
    'Vendor payout recorded.',
  );

  @override
  Widget build(BuildContext context) {
    return StudioPageTheme(
      wedding: true,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.role == WeddingAccountRole.vendor
                ? 'Vendor Settlement'
                : 'Order Payments',
          ),
          actions: [
            IconButton(
              onPressed: _refresh,
              tooltip: 'Refresh payments',
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: FutureBuilder<WeddingOrderFinance>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Could not load order payments.'),
                      TextButton(
                        onPressed: _refresh,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                );
              }
              return _content(snapshot.requireData);
            },
          ),
        ),
      ),
    );
  }

  Widget _content(WeddingOrderFinance finance) {
    final isClient = widget.role == WeddingAccountRole.client;
    final isAdmin = widget.role == WeddingAccountRole.admin;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          widget.order.packageTitle,
          style: StudioTheme.heading(StudioTheme.weddingInk),
        ),
        Text(widget.order.businessName),
        const SizedBox(height: 12),
        _card([
          _amount('Order total', finance.total),
          _amount('Verified payments', finance.verified),
          _amount('Client balance', finance.balance),
          if (finance.commission case final commission?)
            _amount(
              finance.commissionBps == null
                  ? 'Vowora commission'
                  : 'Vowora commission (${NumberFormat('0.##').format(finance.commissionBps! / 100)}%)',
              commission,
            ),
          if (finance.vendorPaid case final paid?)
            _amount('Vendor payouts', paid),
          if (finance.vendorDue case final due?) _amount('Vendor due', due),
        ]),
        if (isClient && finance.balance > 0) ...[
          const SizedBox(height: 12),
          if (finance.awaitingReview)
            const Text('Your payment is awaiting Admin verification.')
          else if (finance.method == null)
            const Text(
              'Merchant payment instructions are not available for this order.',
            )
          else
            ElevatedButton.icon(
              onPressed: () => _submitPayment(finance),
              icon: const Icon(Icons.payments_outlined),
              label: const Text('Pay order balance'),
            ),
        ],
        if (isClient || isAdmin) ...[
          const SizedBox(height: 18),
          Text(
            'Payment history',
            style: StudioTheme.heading(StudioTheme.weddingInk, size: 19),
          ),
          const SizedBox(height: 8),
          if (finance.payments.isEmpty) const Text('No payments submitted.'),
          for (final payment in finance.payments) ...[
            _card([
              _amount(switch (payment.status) {
                'verified' => 'Verified',
                'rejected' => 'Rejected',
                _ => 'Awaiting verification',
              }, payment.amount),
              Text(
                '${weddingPaymentMethodLabel(payment.method)} · ${payment.reference}',
              ),
              Text(DateFormat.yMMMd().format(payment.submittedAt.toLocal())),
              if (payment.rejectionReason case final reason?) Text(reason),
              if (isAdmin && payment.isPending)
                Wrap(
                  spacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: () => _review(payment, approve: true),
                      child: const Text('Verify'),
                    ),
                    OutlinedButton(
                      onPressed: () => _review(payment, approve: false),
                      child: const Text('Reject'),
                    ),
                  ],
                ),
            ]),
            const SizedBox(height: 8),
          ],
        ],
        if (!isClient) ...[
          const SizedBox(height: 18),
          Text(
            'Payout history',
            style: StudioTheme.heading(StudioTheme.weddingInk, size: 19),
          ),
          const SizedBox(height: 8),
          if (isAdmin &&
              (finance.vendorDue ?? 0) > 0 &&
              !finance.payments.any(
                (payment) => payment.isDemo && payment.status == 'verified',
              ))
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton(
                onPressed: () => _recordPayout(finance.vendorDue!),
                child: const Text('Record vendor payout'),
              ),
            ),
          if (finance.payouts.isEmpty) const Text('No payouts recorded.'),
          for (final payout in finance.payouts) ...[
            _card([
              _amount('Transfer recorded', payout.amount),
              Text(payout.reference),
              Text(DateFormat.yMMMd().format(payout.recordedAt.toLocal())),
            ]),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  Widget _card(List<Widget> children) => Container(
    decoration: StudioTheme.card(
      fill: StudioTheme.weddingSurface,
      outline: StudioTheme.weddingBorder,
    ),
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _amount(String label, num amount) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            _money(amount),
            textAlign: TextAlign.end,
            style: StudioTheme.heading(StudioTheme.weddingAccent, size: 15),
          ),
        ),
      ],
    ),
  );
}

typedef _FinanceInput = ({
  String id,
  String reference,
  bool advance,
  num? amount,
  String? method,
});

class _FinanceActionDialog extends StatefulWidget {
  const _FinanceActionDialog({
    required this.title,
    required this.action,
    required this.onSave,
    this.description,
    this.paymentQuote,
    this.fixedAdvance,
    this.payoutLimit,
    this.reject = false,
  });

  final String title;
  final String action;
  final String? description;
  final WeddingOrderFinance? paymentQuote;
  final bool? fixedAdvance;
  final num? payoutLimit;
  final bool reject;
  final Future<void> Function(_FinanceInput) onSave;

  @override
  State<_FinanceActionDialog> createState() => _FinanceActionDialogState();
}

class _FinanceActionDialogState extends State<_FinanceActionDialog> {
  final _form = GlobalKey<FormState>();
  final _requestId = const Uuid().v4();
  final _reference = TextEditingController();
  late final _amount = TextEditingController(
    text: widget.payoutLimit?.toStringAsFixed(2),
  );
  late bool _advance = widget.fixedAdvance ?? false;
  WeddingPaymentCategory _category = WeddingPaymentCategory.mobileBanking;
  String _wallet = 'bkash_demo';
  String? _bank;
  bool _saving = false;
  String? _error;

  bool get _isDemoCard =>
      widget.paymentQuote?.offersDemoMethods == true &&
      _category == WeddingPaymentCategory.card;

  String get _demoRecipient =>
      (weddingDemoWallets.keys.toList().indexOf(_wallet) + 1)
          .toString()
          .padLeft(11, '0');

  Future<void> _copyDemoRecipient() async {
    await Clipboard.setData(ClipboardData(text: _demoRecipient));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Demo recipient number copied')),
    );
  }

  @override
  void dispose() {
    _reference.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final quote = widget.paymentQuote;
    final method = quote?.offersDemoMethods == true
        ? switch (_category) {
            WeddingPaymentCategory.card => 'card_demo',
            WeddingPaymentCategory.netBanking => _bank!,
            WeddingPaymentCategory.mobileBanking => _wallet,
          }
        : quote?.method;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave((
        id: _requestId,
        reference: _isDemoCard
            ? 'DEMO-CARD-${_requestId.toUpperCase()}'
            : _reference.text.trim(),
        advance: _advance,
        method: method,
        amount: quote == null
            ? num.tryParse(_amount.text.trim())
            : _advance
            ? quote.advance
            : quote.balance,
      ));
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error =
            error is PostgrestException &&
                {'P0001', '22023'}.contains(error.code)
            ? error.message
            : 'Could not save. Check your connection or refresh the order.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final quote = widget.paymentQuote;
    final limit = widget.payoutLimit;
    final showReference =
        (quote != null && !_isDemoCard) || limit != null || widget.reject;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(
          quote == null ? widget.title : 'Wedding checkout',
          style: quote == null
              ? null
              : StudioTheme.heading(StudioTheme.weddingInk, size: 22),
        ),
        constraints: quote == null ? null : const BoxConstraints(maxWidth: 520),
        backgroundColor: quote == null ? null : StudioTheme.weddingSurface,
        surfaceTintColor: quote == null ? null : Colors.transparent,
        contentPadding: quote == null
            ? null
            : const EdgeInsets.fromLTRB(20, 12, 20, 16),
        actionsPadding: quote == null
            ? null
            : const EdgeInsets.fromLTRB(20, 8, 20, 16),
        scrollable: true,
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.description case final description?) Text(description),
              if (quote != null) ...[
                if (quote.advance != null && widget.fixedAdvance == null) ...[
                  Wrap(
                    spacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Full Payment'),
                        selected: !_advance,
                        onSelected: _saving
                            ? null
                            : (_) => setState(() => _advance = false),
                      ),
                      ChoiceChip(
                        label: const Text('50% Half Advance'),
                        selected: _advance,
                        onSelected: _saving
                            ? null
                            : (_) => setState(() => _advance = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: StudioTheme.weddingAccent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              quote.offersDemoMethods
                                  ? 'Amount to simulate'
                                  : 'Amount to pay',
                              style: StudioTheme.body(
                                StudioTheme.weddingTint,
                                size: 12,
                              ),
                            ),
                            Text(
                              _money(_advance ? quote.advance! : quote.balance),
                              style: StudioTheme.body(Colors.white, size: 24)
                                  .copyWith(
                                    height: 1.2,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.receipt_long_outlined,
                        color: StudioTheme.weddingTint,
                      ),
                    ],
                  ),
                ),
                if (quote.offersDemoMethods) ...[
                  const SizedBox(height: 10),
                  WeddingPaymentMethodPicker(
                    selected: _category,
                    onSelected: (category) {
                      if (!_saving) setState(() => _category = category);
                    },
                  ),
                  const SizedBox(height: 10),
                  if (_category == WeddingPaymentCategory.mobileBanking) ...[
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final wallet in weddingDemoWallets.entries)
                          ChoiceChip(
                            label: Text(wallet.value),
                            selected: _wallet == wallet.key,
                            onSelected: _saving
                                ? null
                                : (_) => setState(() => _wallet = wallet.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    DecoratedBox(
                      decoration: StudioTheme.card(
                        fill: StudioTheme.weddingTint,
                        outline: StudioTheme.weddingBorder,
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        leading: const Icon(
                          Icons.phone_android_rounded,
                          color: StudioTheme.weddingAccent,
                        ),
                        title: Text(
                          '${weddingDemoWallets[_wallet]} demo recipient number',
                          style: StudioTheme.body(
                            StudioTheme.weddingMuted,
                            size: 12,
                          ),
                        ),
                        subtitle: SelectableText(
                          _demoRecipient,
                          style: StudioTheme.body(
                            StudioTheme.weddingInk,
                            size: 15,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        trailing: IconButton(
                          tooltip: 'Copy recipient number',
                          onPressed: _copyDemoRecipient,
                          icon: const Icon(Icons.copy_outlined),
                        ),
                      ),
                    ),
                  ],
                  if (_category == WeddingPaymentCategory.netBanking)
                    DropdownButtonFormField<String>(
                      initialValue: _bank,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Select a bank',
                        prefixIcon: Icon(Icons.account_balance_outlined),
                      ),
                      items: [
                        for (final bank in weddingDemoBanks.entries)
                          DropdownMenuItem(
                            value: bank.key,
                            child: Text(bank.value),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (bank) => setState(() => _bank = bank),
                      validator: (bank) =>
                          bank == null ? 'Select your bank.' : null,
                    ),
                  if (_isDemoCard) _DemoCardFields(enabled: !_saving),
                ] else
                  Text('Method: ${weddingPaymentMethodLabel(quote.method!)}'),
                if (!_isDemoCard)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      quote.instructions!,
                      style: StudioTheme.body(
                        StudioTheme.weddingMuted,
                        size: 12,
                      ),
                    ),
                  ),
              ],
              if (limit != null) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _amount,
                  enabled: !_saving,
                  decoration: InputDecoration(
                    labelText: 'Amount (BDT)',
                    helperText: 'Available ${_money(limit)}',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(text)) {
                      return 'Enter an amount with up to two decimal places.';
                    }
                    final amount = num.parse(text);
                    return amount > 0 && amount <= limit
                        ? null
                        : 'Enter an amount within the available balance.';
                  },
                ),
              ],
              if (showReference) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _reference,
                  enabled: !_saving,
                  maxLength: widget.reject ? 300 : 80,
                  maxLines: widget.reject ? 3 : 1,
                  decoration: InputDecoration(
                    prefixIcon: widget.reject
                        ? null
                        : const Icon(Icons.tag_rounded),
                    labelText: widget.reject
                        ? 'Reason for rejection'
                        : quote?.offersDemoMethods != true
                        ? 'Transaction reference'
                        : _category == WeddingPaymentCategory.netBanking
                        ? 'Bank receipt transaction ID'
                        : 'Transaction ID',
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (widget.reject) {
                      return text.isEmpty ? 'Enter a reason.' : null;
                    }
                    if (quote?.offersDemoMethods == true &&
                        (!text.toUpperCase().startsWith('DEMO-') ||
                            text.length <= 5)) {
                      return 'Enter a test reference such as DEMO-1001.';
                    }
                    return RegExp(
                          r'^[A-Z0-9][A-Z0-9._/-]{2,79}$',
                        ).hasMatch(text.toUpperCase())
                        ? null
                        : 'Enter the reference from the transfer receipt.';
                  },
                ),
              ],
              if (_error case final error?)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: Text(
              _saving
                  ? 'Saving…'
                  : _isDemoCard
                  ? 'Pay (Demo)'
                  : widget.action,
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoCardFields extends StatelessWidget {
  const _DemoCardFields({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(
        'Use the demo card below. Do not enter real card details.',
        style: StudioTheme.body(StudioTheme.weddingMuted, size: 12),
      ),
      TextFormField(
        enabled: enabled,
        decoration: const InputDecoration(
          labelText: 'Card number',
          helperText: 'Demo card 4242 4242 4242 4242',
          prefixIcon: Icon(Icons.credit_card_outlined),
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
          LengthLimitingTextInputFormatter(19),
        ],
        validator: (value) => value?.replaceAll(' ', '') == '4242424242424242'
            ? null
            : 'Use the demo card number shown above.',
      ),
      TextFormField(
        enabled: enabled,
        decoration: const InputDecoration(
          labelText: 'Expiry date (MM/YY)',
          hintText: '12/40',
        ),
        keyboardType: TextInputType.datetime,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9/]')),
          LengthLimitingTextInputFormatter(5),
        ],
        validator: (value) {
          final match = RegExp(
            r'^(0[1-9]|1[0-2])/?(\d{2})$',
          ).firstMatch(value ?? '');
          if (match == null) return 'Enter a valid month and year.';
          final expires = DateTime(
            2000 + int.parse(match[2]!),
            int.parse(match[1]!) + 1,
          );
          return expires.isAfter(DateTime.now())
              ? null
              : 'Use a future expiry date.';
        },
      ),
      TextFormField(
        enabled: enabled,
        decoration: const InputDecoration(
          labelText: 'CVV / CVC',
          hintText: '123',
        ),
        keyboardType: TextInputType.number,
        obscureText: true,
        enableSuggestions: false,
        autocorrect: false,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        validator: (value) => value?.length == 3 ? null : 'Enter 3 digits.',
      ),
    ],
  );
}
