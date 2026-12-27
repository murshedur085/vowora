import 'package:flutter/material.dart';

import '../../core/theme/studio_theme.dart';
import '../../services/wedding_marketplace_repository.dart';

class WeddingIndividualQuotesScreen extends StatefulWidget {
  const WeddingIndividualQuotesScreen({
    super.key,
    this.repository = const WeddingMarketplaceRepository(),
  });

  final WeddingMarketplaceRepository repository;

  @override
  State<WeddingIndividualQuotesScreen> createState() =>
      _WeddingIndividualQuotesScreenState();
}

class _WeddingIndividualQuotesScreenState
    extends State<WeddingIndividualQuotesScreen> {
  late Future<Map<String, dynamic>> _requests = widget.repository
      .listIndividualQuoteRequests();

  void _refresh() {
    final requests = widget.repository.listIndividualQuoteRequests();
    setState(() {
      _requests = requests;
    });
  }

  @override
  Widget build(BuildContext context) => StudioPageTheme(
    wedding: true,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Individual wedding quotes'),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh quotes',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _requests,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: _refresh,
                child: const Text('Could not load quotes. Try again.'),
              ),
            );
          }
          final data = snapshot.requireData;
          final requests = (data['requests'] as List)
              .cast<Map<String, dynamic>>();
          final coordinators = (data['coordinators'] as List)
              .cast<Map<String, dynamic>>();
          if (requests.isEmpty) {
            return const Center(child: Text('No requests awaiting a quote.'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final request in requests)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request['client'] as String,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          "${request['id']} · ${request['event_date']} · ${request['guests']} guests",
                        ),
                        const SizedBox(height: 8),
                        for (final vendor
                            in (request['vendors'] as List)
                                .cast<Map<String, dynamic>>())
                          Text(
                            "${vendor['business_name']} · ${vendor['offer_title'] ?? vendor['category']} · ${vendor['phone']}",
                          ),
                        const SizedBox(height: 8),
                        if (coordinators.isEmpty)
                          const Text(
                            'A coordinating vendor with a published package is required.',
                          )
                        else
                          OutlinedButton(
                            onPressed: () async {
                              final saved = await showDialog<bool>(
                                context: context,
                                barrierDismissible: false,
                                builder: (_) => _QuoteForm(
                                  weddingId: request['id'] as String,
                                  coordinators: coordinators,
                                  repository: widget.repository,
                                ),
                              );
                              if (mounted && saved == true) _refresh();
                            },
                            child: const Text('Send agreed quote to vendor'),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _QuoteForm extends StatefulWidget {
  const _QuoteForm({
    required this.weddingId,
    required this.coordinators,
    required this.repository,
  });

  final String weddingId;
  final List<Map<String, dynamic>> coordinators;
  final WeddingMarketplaceRepository repository;

  @override
  State<_QuoteForm> createState() => _QuoteFormState();
}

class _QuoteFormState extends State<_QuoteForm> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  String? _vendorId;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.repository.setIndividualQuote(
        weddingId: widget.weddingId,
        vendorId: _vendorId!,
        total: num.parse(_amount.text.trim()),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error =
            'Could not save the quote. Refresh the requests and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: const Text('Confirmed service quote'),
      scrollable: true,
      content: Form(
        key: _form,
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Coordinating vendor',
                ),
                items: [
                  for (final vendor in widget.coordinators)
                    DropdownMenuItem(
                      value: vendor['id'] as String,
                      child: Text(
                        vendor['name'] as String,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _saving ? null : (id) => _vendorId = id,
                validator: (id) => id == null
                    ? 'Select the vendor who agreed to handle this plan.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _amount,
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Agreed total (BDT)',
                ),
                validator: (value) {
                  final amount = value?.trim() ?? '';
                  return RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(amount) &&
                          num.parse(amount) >= 0.02
                      ? null
                      : 'Enter the agreed price in BDT.';
                },
              ),
              if (_error case final error?) Text(error),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: const Text('Send quote'),
        ),
      ],
    ),
  );
}
