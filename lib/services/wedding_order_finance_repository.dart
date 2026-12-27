import '../core/services/supabase_service.dart';

const weddingDemoWallets = {
  'bkash_demo': 'bKash',
  'nagad_demo': 'Nagad',
  'rocket_demo': 'Rocket',
  'upay_demo': 'Upay',
  'cellfin_demo': 'CellFin',
  'cashbaba_demo': 'CashBaba',
  'rainbow_demo': 'Rainbow',
  'tap_demo': 'Tap',
  'ok_wallet_demo': 'OK Wallet',
  'pathao_pay_demo': 'Pathao Pay',
};

const weddingDemoBanks = {
  'sonali_bank_demo': 'Sonali Bank',
  'islami_bank_demo': 'Islami Bank Bangladesh',
  'bank_transfer_demo': 'Other Bank',
};

String weddingPaymentMethodLabel(String method) {
  final demo =
      weddingDemoWallets[method] ??
      weddingDemoBanks[method] ??
      switch (method) {
        'card_demo' => 'Card',
        _ => null,
      };
  return demo == null ? method.replaceAll('_', ' ') : '$demo (Demo)';
}

class WeddingOrderFinance {
  WeddingOrderFinance.fromJson(Map<String, dynamic> json)
    : total = json['total'] as num,
      verified = json['verified'] as num,
      balance = json['balance'] as num,
      advance = json['advance'] as num?,
      method = json['method'] as String?,
      instructions = json['instructions'] as String?,
      commissionBps = json['commission_bps'] as int?,
      commission = json['commission'] as num?,
      vendorDue = json['vendor_due'] as num?,
      vendorPaid = json['vendor_paid'] as num?,
      payments = (json['payments'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(WeddingPaymentEntry.fromJson)
          .toList(),
      payouts = (json['payouts'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(WeddingPayoutEntry.fromJson)
          .toList();

  final num total;
  final num verified;
  final num balance;
  final num? advance;
  final String? method;
  final String? instructions;
  final int? commissionBps;
  final num? commission;
  final num? vendorDue;
  final num? vendorPaid;
  final List<WeddingPaymentEntry> payments;
  final List<WeddingPayoutEntry> payouts;

  bool get awaitingReview => payments.any((entry) => entry.isPending);
  bool get offersDemoMethods => method == 'bkash_demo';
}

class WeddingPaymentEntry {
  WeddingPaymentEntry.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      method = json['method'] as String,
      reference = json['reference'] as String,
      amount = json['amount'] as num,
      status = json['status'] as String,
      submittedAt = DateTime.parse(json['submitted_at'] as String),
      rejectionReason = json['rejection_reason'] as String?;

  final String id;
  final String method;
  final String reference;
  final num amount;
  final String status;
  final DateTime submittedAt;
  final String? rejectionReason;

  bool get isPending => status == 'pending';
  bool get isDemo => method.endsWith('_demo');
}

class WeddingPayoutEntry {
  WeddingPayoutEntry.fromJson(Map<String, dynamic> json)
    : amount = json['amount'] as num,
      reference = json['reference'] as String,
      recordedAt = DateTime.parse(json['recorded_at'] as String);

  final num amount;
  final String reference;
  final DateTime recordedAt;
}

class WeddingOrderFinanceRepository {
  const WeddingOrderFinanceRepository();

  Future<WeddingOrderFinance> load(String orderId) async {
    final result = await SupabaseService.client.rpc(
      'get_wedding_order_finances',
      params: {'p_order_id': orderId},
    );
    return WeddingOrderFinance.fromJson(result as Map<String, dynamic>);
  }

  Future<void> submit({
    required String requestId,
    required String orderId,
    required bool advance,
    required num amount,
    required String method,
    required String reference,
  }) async {
    await SupabaseService.client.rpc(
      'submit_wedding_order_payment',
      params: {
        'p_id': requestId,
        'p_order_id': orderId,
        'p_plan': advance ? 'advance' : 'balance',
        'p_amount': amount,
        'p_method': method,
        'p_reference': reference,
      },
    );
  }

  Future<void> review({
    required String paymentId,
    required bool approve,
    required String reason,
  }) async {
    await SupabaseService.client.rpc(
      'review_wedding_order_payment',
      params: {
        'p_payment_id': paymentId,
        'p_approve': approve,
        'p_reason': reason,
      },
    );
  }

  Future<void> recordPayout({
    required String requestId,
    required String orderId,
    required num amount,
    required String reference,
  }) async {
    await SupabaseService.client.rpc(
      'record_wedding_vendor_payout',
      params: {
        'p_id': requestId,
        'p_order_id': orderId,
        'p_amount': amount,
        'p_reference': reference,
      },
    );
  }
}
