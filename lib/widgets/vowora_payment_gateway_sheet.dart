import 'package:flutter/material.dart';
import '../core/theme/studio_theme.dart';
import 'wedding_payment_method_picker.dart';
import '../models/wedding_booking_model.dart';

class VoworaPaymentGatewaySheet extends StatefulWidget {
  final double payableAmount;
  final WeddingPaymentCategory initialCategory;
  final String serviceTitle;
  final String weddingId;
  final Function(PaymentRecordModel record) onPaymentCompleted;

  const VoworaPaymentGatewaySheet({
    super.key,
    required this.payableAmount,
    required this.serviceTitle,
    required this.weddingId,
    required this.onPaymentCompleted,
    this.initialCategory = WeddingPaymentCategory.mobileBanking,
  });

  static void show(
    BuildContext context, {
    required double payableAmount,
    required String serviceTitle,
    required String weddingId,
    required Function(PaymentRecordModel record) onPaymentCompleted,
    WeddingPaymentCategory initialCategory =
        WeddingPaymentCategory.mobileBanking,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 640),
      backgroundColor: StudioTheme.weddingCanvas,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: VoworaPaymentGatewaySheet(
            initialCategory: initialCategory,
            payableAmount: payableAmount,
            serviceTitle: serviceTitle,
            weddingId: weddingId,
            onPaymentCompleted: onPaymentCompleted,
          ),
        );
      },
    );
  }

  @override
  State<VoworaPaymentGatewaySheet> createState() =>
      _VoworaPaymentGatewaySheetState();
}

class _VoworaPaymentGatewaySheetState extends State<VoworaPaymentGatewaySheet> {
  late WeddingPaymentCategory _selectedCategory = widget.initialCategory;
  String _selectedMobileProvider = 'bKash';
  static const _halfAdvance = '50% Advance (Half Payment)';
  static const _fullPayment = 'Full Payment';
  String _paymentType = _halfAdvance;

  final TextEditingController _trxIdCtrl = TextEditingController(
    text: '8N7X2P9Q1M',
  );
  final TextEditingController _phoneCtrl = TextEditingController(
    text: '+880 1712345678',
  );
  final TextEditingController _cardNumberCtrl = TextEditingController(
    text: '4111 2222 3333 4444',
  );
  final TextEditingController _cardExpiryCtrl = TextEditingController(
    text: '12/28',
  );
  final TextEditingController _cardCvcCtrl = TextEditingController(text: '888');

  final List<Map<String, dynamic>> _mobileProviders = [
    {
      'name': 'bKash',
      'icon': '💖',
      'color': const Color(0xFFE2136E),
      'merchant': '01711223344',
    },
    {
      'name': 'Rocket',
      'icon': '🟣',
      'color': const Color(0xFF8C3494),
      'merchant': '01911223344',
    },
    {
      'name': 'Nagad',
      'icon': '🟠',
      'color': const Color(0xFFF7941D),
      'merchant': '01811223344',
    },
    {
      'name': 'Upay',
      'icon': '🟡',
      'color': const Color(0xFFFFC20E),
      'merchant': '01611223344',
    },
    {
      'name': 'CellFin',
      'icon': '💚',
      'color': const Color(0xFF008037),
      'merchant': '01511223344',
    },
    {
      'name': 'CashBaba',
      'icon': '🟢',
      'color': const Color(0xFF00A859),
      'merchant': '01311223344',
    },
    {
      'name': 'Rainbow',
      'icon': '🌈',
      'color': const Color(0xFFE81123),
      'merchant': '01411223344',
    },
    {
      'name': 'Tap',
      'icon': '🔴',
      'color': const Color(0xFFED1C24),
      'merchant': '01700000000',
    },
    {
      'name': 'OK Wallet',
      'icon': '💛',
      'color': const Color(0xFFF9A825),
      'merchant': '01800000000',
    },
    {
      'name': 'Pathao Pay',
      'icon': '💙',
      'color': const Color(0xFF0072CE),
      'merchant': '01900000000',
    },
  ];

  @override
  void dispose() {
    _trxIdCtrl.dispose();
    _phoneCtrl.dispose();
    _cardNumberCtrl.dispose();
    _cardExpiryCtrl.dispose();
    _cardCvcCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final halfPayable = widget.payableAmount * 0.5;
    final isAdvance = _paymentType == _halfAdvance;
    final actualPayable = isAdvance ? halfPayable : widget.payableAmount;

    return StudioPageTheme(
      wedding: true,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 34,
                  height: 4,
                  decoration: BoxDecoration(
                    color: StudioTheme.weddingBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Record a payment',
                          style: StudioTheme.heading(
                            StudioTheme.weddingInk,
                            size: 23,
                          ),
                        ),
                        Text(
                          'Ref: ${widget.weddingId}',
                          style: StudioTheme.body(
                            StudioTheme.weddingMuted,
                            size: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close payment sheet',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: StudioTheme.card(
                  fill: StudioTheme.weddingSurface,
                  outline: StudioTheme.weddingBorder,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Amount to pay',
                      style: StudioTheme.body(
                        StudioTheme.weddingMuted,
                        size: 12,
                      ),
                    ),
                    Text(
                      '৳${actualPayable.toStringAsFixed(0)}',
                      style: StudioTheme.heading(
                        StudioTheme.weddingAccent,
                        size: 29,
                      ),
                    ),
                    Text(
                      widget.serviceTitle,
                      style: StudioTheme.body(
                        StudioTheme.weddingMuted,
                        size: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Payment Plan',
                      style: StudioTheme.heading(
                        StudioTheme.weddingInk,
                        size: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: WeddingPaymentOption(
                            label: '50% Half Advance',
                            detail: '৳${halfPayable.toStringAsFixed(0)}',
                            icon: Icons.timelapse_rounded,
                            selected: isAdvance,
                            onTap: () =>
                                setState(() => _paymentType = _halfAdvance),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: WeddingPaymentOption(
                            label: 'Full Payment',
                            detail:
                                '৳${widget.payableAmount.toStringAsFixed(0)}',
                            icon: Icons.payments_outlined,
                            selected: !isAdvance,
                            onTap: () =>
                                setState(() => _paymentType = _fullPayment),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              WeddingPaymentMethodPicker(
                selected: _selectedCategory,
                onSelected: (category) =>
                    setState(() => _selectedCategory = category),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: StudioTheme.card(
                  fill: StudioTheme.weddingSurface,
                  outline: StudioTheme.weddingBorder,
                ),
                child: switch (_selectedCategory) {
                  WeddingPaymentCategory.mobileBanking => _mobileBanking(),
                  WeddingPaymentCategory.card => _card(),
                  WeddingPaymentCategory.netBanking => _netBanking(),
                },
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => _submit(actualPayable),
                style: StudioTheme.primary(StudioTheme.weddingAccent),
                child: Text('Pay ৳${actualPayable.toStringAsFixed(0)}'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileBanking() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mobile wallet',
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 16),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 6.0;
            final columns = constraints.maxWidth >= 350 ? 3 : 2;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final provider in _mobileProviders)
                  _walletOption(provider, width),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: StudioTheme.card(
            fill: StudioTheme.weddingTint,
            outline: StudioTheme.weddingBorder,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: StudioTheme.weddingAccent,
                size: 17,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Send Money / Cash Out to $_selectedMobileProvider Merchant: 01711223344, then enter TrxID below.',
                  style: StudioTheme.body(StudioTheme.weddingInk, size: 11),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _field(_trxIdCtrl, 'TrxID (Transaction ID)'),
        const SizedBox(height: 8),
        _field(
          _phoneCtrl,
          'Sender Phone Number',
          keyboard: TextInputType.phone,
        ),
      ],
    );
  }

  Widget _walletOption(Map<String, dynamic> provider, double width) {
    final name = provider['name'] as String;
    final selected = _selectedMobileProvider == name;
    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected
              ? StudioTheme.weddingTint
              : StudioTheme.weddingSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: BorderSide(
              color: selected
                  ? StudioTheme.weddingAccent
                  : StudioTheme.weddingBorder,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => setState(() => _selectedMobileProvider = name),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    color: provider['color'] as Color,
                    size: 9,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      name,
                      style: StudioTheme.body(StudioTheme.weddingInk, size: 11),
                    ),
                  ),
                  if (selected)
                    const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: StudioTheme.weddingAccent,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Card details',
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 16),
        ),
        const SizedBox(height: 10),
        _field(_cardNumberCtrl, 'Card Number', keyboard: TextInputType.number),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _field(_cardExpiryCtrl, 'Expiry (MM/YY)')),
            const SizedBox(width: 8),
            Expanded(child: _field(_cardCvcCtrl, 'CVV / CVC', obscure: true)),
          ],
        ),
      ],
    );
  }

  Widget _netBanking() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Net banking providers',
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 16),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final bank in [
              'Islami Bank',
              'City Touch',
              'DBBL Nexus',
              'EBL Skybanking',
              'BRAC Bank',
            ])
              Chip(
                label: Text(
                  bank,
                  style: StudioTheme.body(StudioTheme.weddingInk, size: 11),
                ),
                backgroundColor: StudioTheme.weddingTint,
                side: const BorderSide(color: StudioTheme.weddingBorder),
              ),
          ],
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType? keyboard,
    bool obscure = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      obscureText: obscure,
      decoration: InputDecoration(labelText: label),
    );
  }

  void _submit(double actualPayable) {
    final invoiceNo =
        'INV-2026-${(1000 + (DateTime.now().millisecondsSinceEpoch % 8999))}';
    final methodStr = _selectedCategory == WeddingPaymentCategory.mobileBanking
        ? _selectedMobileProvider
        : (_selectedCategory == WeddingPaymentCategory.card
              ? 'Credit Card'
              : 'Net Banking');

    final record = PaymentRecordModel(
      id: 'pay_${DateTime.now().millisecondsSinceEpoch}',
      weddingId: widget.weddingId,
      date: DateTime.now(),
      serviceName: widget.serviceTitle,
      amount: actualPayable,
      paymentMethod: methodStr,
      transactionId: _trxIdCtrl.text.trim(),
      senderPhone: _phoneCtrl.text.trim(),
      paymentType: _paymentType,
      invoiceNo: invoiceNo,
      status: 'Pending Verification',
    );

    widget.onPaymentCompleted(record);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Payment Submitted via $methodStr! Status: Pending Verification (Invoice: $invoiceNo) 💳',
        ),
        backgroundColor: StudioTheme.weddingAccent,
      ),
    );
  }
}
