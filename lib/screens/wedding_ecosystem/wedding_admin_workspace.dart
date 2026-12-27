import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/studio_theme.dart';
import '../../models/wedding_account_role.dart';
import '../../models/wedding_marketplace.dart';
import '../../services/wedding_order_finance_repository.dart';
import '../../services/wedding_workspace_repository.dart';
import 'wedding_individual_quotes_screen.dart';
import 'wedding_marketplace_screen.dart';
import 'wedding_order_finance_screen.dart';
import 'wedding_workspace_banner.dart';

String _money(Object? value) =>
    NumberFormat.currency(locale: 'en', symbol: '৳').format(value as num? ?? 0);

String _day(Object? value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  return date == null ? '' : DateFormat.yMMMd().format(date.toLocal());
}

enum _AdminSection { overview, orders, payments, accounts }

class WeddingAdminWorkspace extends StatefulWidget {
  const WeddingAdminWorkspace({
    super.key,
    required this.onSignOut,
    this.repository = const WeddingWorkspaceRepository(),
    this.finance = const WeddingOrderFinanceRepository(),
  });

  final VoidCallback onSignOut;
  final WeddingWorkspaceRepository repository;
  final WeddingOrderFinanceRepository finance;

  @override
  State<WeddingAdminWorkspace> createState() => _WeddingAdminWorkspaceState();
}

class _WeddingAdminWorkspaceState extends State<WeddingAdminWorkspace> {
  int _revision = 0;

  @override
  Widget build(BuildContext context) => StudioPageTheme(
    wedding: true,
    child: DefaultTabController(
      length: _AdminSection.values.length,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Admin Panel'),
          actions: [
            IconButton(
              onPressed: () => setState(() => _revision++),
              tooltip: 'Refresh workspace',
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              onPressed: widget.onSignOut,
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Orders'),
              Tab(text: 'Payments'),
              Tab(text: 'Accounts'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final section in _AdminSection.values)
              _AdminPage(
                key: ValueKey((section, _revision)),
                section: section,
                repository: widget.repository,
                finance: widget.finance,
              ),
          ],
        ),
      ),
    ),
  );
}

class _AdminPage extends StatefulWidget {
  const _AdminPage({
    super.key,
    required this.section,
    required this.repository,
    required this.finance,
  });

  final _AdminSection section;
  final WeddingWorkspaceRepository repository;
  final WeddingOrderFinanceRepository finance;

  @override
  State<_AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<_AdminPage> {
  static const _pageSize = 25;
  int _offset = 0;
  late Future<Map<String, dynamic>> _data = _load();

  Future<Map<String, dynamic>> _load() =>
      widget.repository.admin(widget.section.name, offset: _offset);

  void _refresh({int? offset}) {
    setState(() {
      _offset = offset ?? _offset;
      _data = _load();
    });
  }

  Future<void> _openOrder(WeddingPackageOrder order) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => WeddingOrderFinanceScreen(
          order: order,
          role: WeddingAccountRole.admin,
          repository: widget.finance,
        ),
      ),
    );
    if (mounted) _refresh();
  }

  Future<void> _review(
    Map<String, dynamic> receipt, {
    required bool approve,
  }) async {
    final reviewed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ReviewReceipt(
        receipt: receipt,
        approve: approve,
        onReview: (reason) => receipt['legacy'] == true
            ? widget.repository.reviewLegacyReceipt(
                receipt['id'] as String,
                approve: approve,
                reason: reason,
              )
            : widget.finance.review(
                paymentId: receipt['id'] as String,
                approve: approve,
                reason: reason,
              ),
      ),
    );
    if (mounted && reviewed == true) {
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(approve ? 'Payment approved.' : 'Payment declined.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _data,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return Center(
          child: TextButton(
            onPressed: _refresh,
            child: const Text('Could not load Supabase data. Try again.'),
          ),
        );
      }
      final data = snapshot.requireData;
      final rows = (data['rows'] as List? ?? const [])
          .cast<Map<String, dynamic>>();
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.section == _AdminSection.overview)
                ..._overview(data)
              else ...[
                if (rows.isEmpty)
                  Text(switch (widget.section) {
                    _AdminSection.orders => 'No wedding orders yet.',
                    _AdminSection.payments => 'No payment records yet.',
                    _ => 'No Client or Vendor accounts yet.',
                  }),
                for (final row in rows.take(_pageSize))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: switch (widget.section) {
                      _AdminSection.orders => _orderCard(row),
                      _AdminSection.payments => _paymentCard(row),
                      _ => _accountCard(row),
                    },
                  ),
                if (_offset > 0 || rows.length > _pageSize)
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: _offset == 0
                            ? null
                            : () => _refresh(offset: _offset - _pageSize),
                        child: const Text('Previous'),
                      ),
                      TextButton(
                        onPressed: rows.length <= _pageSize
                            ? null
                            : () => _refresh(offset: _offset + _pageSize),
                        child: const Text('Next page'),
                      ),
                    ],
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );

  List<Widget> _overview(Map<String, dynamic> data) => [
    const WeddingWorkspaceBanner(
      title: 'Wedding operations',
      subtitle:
          'Review orders, verify payments and see how vendors are using Vowora.',
    ),
    const SizedBox(height: 16),
    LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 650 ? 4 : 2;
        final width = (constraints.maxWidth - 10 * (columns - 1)) / columns;
        final metrics = [
          ('Clients', '${data['clients']}', Icons.groups_outlined),
          ('Vendors', '${data['vendors']}', Icons.storefront_outlined),
          ('Orders placed', '${data['orders']}', Icons.receipt_long_outlined),
          (
            'Awaiting vendor',
            '${data['pending_orders']}',
            Icons.pending_actions_outlined,
          ),
          (
            'Payment reviews',
            '${data['pending_payments']}',
            Icons.fact_check_outlined,
          ),
          (
            'Published packages',
            '${data['live_packages']}',
            Icons.inventory_2_outlined,
          ),
          (
            'Verified order payments',
            _money(data['verified_amount']),
            Icons.payments_outlined,
          ),
          (
            'Vendor payouts',
            _money(data['payout_amount']),
            Icons.account_balance_wallet_outlined,
          ),
        ];
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (label, value, icon) in metrics)
              SizedBox(
                width: width,
                child: WeddingWorkspaceMetric(
                  label: label,
                  value: value,
                  icon: icon,
                ),
              ),
          ],
        );
      },
    ),
    const SizedBox(height: 14),
    Wrap(
      spacing: 8,
      children: [
        FilledButton.icon(
          onPressed: () => DefaultTabController.of(
            context,
          ).animateTo(_AdminSection.payments.index),
          icon: const Icon(Icons.fact_check_outlined),
          label: const Text('Review payments'),
        ),
        OutlinedButton.icon(
          onPressed: () => Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => const WeddingIndividualQuotesScreen(),
            ),
          ),
          icon: const Icon(Icons.request_quote_outlined),
          label: const Text('Individual wedding quotes'),
        ),
        OutlinedButton.icon(
          onPressed: () => Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const Text('Vendor packages')),
                body: const SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: WeddingAdminPackagesSection(),
                ),
              ),
            ),
          ),
          icon: const Icon(Icons.inventory_2_outlined),
          label: const Text('Vendor packages'),
        ),
      ],
    ),
  ];

  Widget _orderCard(Map<String, dynamic> row) {
    final booking = WeddingPackageOrder.fromJson(
      row['booking'] as Map<String, dynamic>,
    );
    final verified = row['verified'] as num? ?? 0;
    return _RecordCard(
      title: booking.packageTitle,
      status: booking.isConfirmed ? 'Vendor confirmed' : 'Awaiting vendor',
      children: [
        Text('${booking.clientName} · ${row['client_email'] ?? ''}'),
        Text('${booking.businessName} · ${_day(booking.eventDate)}'),
        Text(
          'Order total ${_money(booking.price)} · Verified ${_money(verified)}',
        ),
        if ((row['pending'] as num? ?? 0) > 0)
          const Text('Payment awaiting Admin review'),
        Text(booking.id, style: Theme.of(context).textTheme.bodySmall),
        if (booking.isConfirmed)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => _openOrder(booking),
              child: const Text('Payments & payout'),
            ),
          ),
      ],
    );
  }

  Widget _paymentCard(Map<String, dynamic> row) {
    final status = row['status'] as String;
    final order = row['booking'] as Map<String, dynamic>?;
    return _RecordCard(
      title: '${_money(row['amount'])} · ${row['title']}',
      status: switch (status) {
        'pending' => 'Needs review',
        'verified' => 'Approved',
        'rejected' => 'Declined',
        _ => 'Recorded',
      },
      children: [
        Text(
          '${row['client'] ?? 'Client'}${row['vendor'] == null ? '' : ' · ${row['vendor']}'}',
        ),
        SelectableText(
          '${weddingPaymentMethodLabel(row['method'] as String? ?? 'Payment')} · ${row['reference'] ?? 'Reference unavailable'}',
        ),
        Text(
          '${_day(row['submitted'])}${row['legacy'] == true ? ' · Wedding receipt' : ''}',
        ),
        if (row['rejection_reason'] case final String reason) Text(reason),
        if (status == 'pending' || order != null)
          Wrap(
            spacing: 8,
            children: [
              if (status == 'pending') ...[
                FilledButton(
                  onPressed: () => _review(row, approve: true),
                  child: const Text('Approve'),
                ),
                OutlinedButton(
                  onPressed: () => _review(row, approve: false),
                  child: const Text('Decline'),
                ),
              ],
              if (order != null)
                TextButton(
                  onPressed: () =>
                      _openOrder(WeddingPackageOrder.fromJson(order)),
                  child: const Text('View order'),
                ),
            ],
          ),
      ],
    );
  }

  Widget _accountCard(Map<String, dynamic> row) {
    final vendor = row['role'] == 'vendor';
    return _RecordCard(
      title: row['name'] as String,
      status: vendor ? 'Vendor' : 'Client',
      children: [
        if (row['email'] case final String email) SelectableText(email),
        Text('Joined ${_day(row['created_at'])} · ${row['orders']} orders'),
        if (vendor) ...[
          Text('${row['published']} published · ${row['drafts']} drafts'),
          if (row['last_package'] != null)
            Text('Last package activity ${_day(row['last_package'])}'),
        ],
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.title,
    required this.status,
    required this.children,
  });

  final String title;
  final String status;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tone = switch (status) {
      'Declined' => Theme.of(context).colorScheme.error,
      'Awaiting vendor' || 'Needs review' => const Color(0xFF805321),
      _ => StudioTheme.weddingAccent,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: StudioTheme.card(
        fill: StudioTheme.weddingSurface,
        outline: StudioTheme.weddingBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                title,
                style: StudioTheme.heading(StudioTheme.weddingInk, size: 18),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: .11),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Text(
                    status,
                    style: TextStyle(color: tone, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

class _ReviewReceipt extends StatefulWidget {
  const _ReviewReceipt({
    required this.receipt,
    required this.approve,
    required this.onReview,
  });

  final Map<String, dynamic> receipt;
  final bool approve;
  final Future<void> Function(String) onReview;

  @override
  State<_ReviewReceipt> createState() => _ReviewReceiptState();
}

class _ReviewReceiptState extends State<_ReviewReceipt> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onReview(_reason.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(widget.approve ? 'Approve payment?' : 'Decline payment?'),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_money(widget.receipt['amount'])} · ${widget.receipt['reference'] ?? 'Reference unavailable'}',
            ),
            const SizedBox(height: 8),
            if (widget.approve)
              Text(
                (widget.receipt['method'] as String?)?.endsWith('_demo') == true
                    ? 'Approve this demo reference to test checkout. No money was transferred.'
                    : 'Check the transfer amount and reference against the merchant statement.',
              )
            else
              TextFormField(
                controller: _reason,
                enabled: !_saving,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Reason for declining',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a reason.'
                    : null,
              ),
            if (_failed)
              const Text(
                'Could not review this payment. Refresh the list and try again.',
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(
            _saving
                ? 'Saving…'
                : widget.approve
                ? 'Approve payment'
                : 'Decline payment',
          ),
        ),
      ],
    ),
  );
}
