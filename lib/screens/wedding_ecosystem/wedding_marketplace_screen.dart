import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/studio_theme.dart';
import '../../models/wedding_account_role.dart';
import '../../models/wedding_marketplace.dart';
import '../../models/wedding_manager_step.dart';
import '../../models/wedding_package_template.dart';
import '../../models/wedding_vendor_listing.dart';
import '../../services/wedding_marketplace_repository.dart';
import 'sylhet_vendor_directory.dart';
import 'wedding_order_finance_screen.dart';
import 'wedding_package_recommendations.dart';
import 'wedding_vendor_overview.dart';

String _money(num amount) =>
    NumberFormat.currency(locale: 'en', symbol: '৳').format(amount);
String _date(DateTime date) => DateFormat.yMMMd().format(date);

class WeddingMarketplaceScreen extends StatefulWidget {
  const WeddingMarketplaceScreen({
    super.key,
    this.vendor = false,
    this.vendorName,
    this.openOrders = false,
    this.showOverview = false,
    this.onSignOut,
    this.repository = const WeddingMarketplaceRepository(),
  });

  final bool vendor;
  final String? vendorName;
  final bool openOrders;
  final bool showOverview;
  final VoidCallback? onSignOut;
  final WeddingMarketplaceRepository repository;

  @override
  State<WeddingMarketplaceScreen> createState() =>
      _WeddingMarketplaceScreenState();
}

class _WeddingMarketplaceScreenState extends State<WeddingMarketplaceScreen> {
  int _ordersRevision = 0;

  @override
  Widget build(BuildContext context) {
    final vendor = widget.vendor;
    final overview = vendor && widget.showOverview;
    return StudioPageTheme(
      wedding: true,
      child: DefaultTabController(
        length: vendor && !overview ? 2 : 3,
        initialIndex: widget.openOrders ? (overview ? 2 : 1) : 0,
        child: Scaffold(
          appBar: AppBar(
            title: Text(vendor ? 'Vendor Home' : 'Wedding Marketplace'),
            actions: [
              if (widget.onSignOut != null)
                IconButton(
                  onPressed: widget.onSignOut,
                  tooltip: 'Sign out',
                  icon: const Icon(Icons.logout_rounded),
                ),
            ],
            bottom: TabBar(
              tabs: [
                if (overview) const Tab(text: 'Overview'),
                const Tab(text: 'Packages'),
                Tab(text: vendor ? 'Incoming Orders' : 'My Orders'),
                if (!vendor) const Tab(text: 'Directory'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              if (overview)
                WeddingVendorOverview(
                  vendorName: widget.vendorName ?? 'Vendor workspace',
                ),
              ListView(
                key: const PageStorageKey('wedding-packages'),
                padding: const EdgeInsets.all(16),
                children: [
                  _PackageSection(
                    vendor: vendor,
                    businessName: widget.vendorName,
                    repository: widget.repository,
                    onOrderPlaced: () => setState(() => _ordersRevision++),
                  ),
                ],
              ),
              ListView(
                key: const PageStorageKey('wedding-orders'),
                padding: const EdgeInsets.all(16),
                children: [
                  WeddingOrdersSection(
                    key: ValueKey(_ordersRevision),
                    vendor: vendor,
                    repository: widget.repository,
                  ),
                ],
              ),
              if (!vendor) SylhetVendorDirectory(repository: widget.repository),
            ],
          ),
        ),
      ),
    );
  }
}

class _PackageSection extends StatefulWidget {
  const _PackageSection({
    required this.vendor,
    required this.repository,
    required this.onOrderPlaced,
    this.businessName,
    this.admin = false,
  });

  final bool vendor;
  final WeddingMarketplaceRepository repository;
  final VoidCallback onOrderPlaced;
  final String? businessName;
  final bool admin;

  @override
  State<_PackageSection> createState() => _PackageSectionState();
}

class _PackageSectionState extends State<_PackageSection> {
  late Future<List<WeddingVendorPackage>> _packages = _load();

  Future<List<WeddingVendorPackage>> _load() => widget.admin
      ? widget.repository.listAdminPackages()
      : widget.repository.listPackages(vendor: widget.vendor);

  void _refresh() {
    final packages = _load();
    setState(() {
      _packages = packages;
    });
  }

  Future<void> _openPackageForm({
    WeddingVendorPackage? package,
    WeddingPackageTemplate? template,
    WeddingVendorPackage? venueSource,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PackageEditor(
        repository: widget.repository,
        package: package,
        template: template,
        businessName: venueSource?.businessName ?? widget.businessName,
        suggestedVenue: venueSource?.venue,
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            package == null ? 'Package saved.' : 'Package updated.',
          ),
        ),
      );
    }
  }

  Future<void> _order(WeddingVendorPackage package) async {
    final requested = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _OrderForm(repository: widget.repository, package: package),
    );
    if (!mounted) return;
    if (requested == true) {
      widget.onOrderPlaced();
      DefaultTabController.of(context).animateTo(1);
    } else {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder<List<WeddingVendorPackage>>(
          future: _packages,
          builder: (context, snapshot) {
            final packages = snapshot.data ?? const <WeddingVendorPackage>[];
            final ready =
                snapshot.connectionState == ConnectionState.done &&
                !snapshot.hasError;
            final savedTemplates = {
              for (final package in packages) ?package.templateKey: package,
            };
            final venueSource = packages
                .where((package) => package.published && package.venue != null)
                .firstOrNull;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.vendor) ...[
                  WeddingPackageRecommendations(
                    savedTemplates: savedTemplates,
                    onSelect: ready
                        ? (template) => _openPackageForm(
                            template: template,
                            venueSource: venueSource,
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                ],
                _SectionTitle(
                  title: widget.vendor ? 'Your packages' : 'Wedding packages',
                  onRefresh: _refresh,
                  action: widget.vendor
                      ? TextButton.icon(
                          onPressed: () => _openPackageForm(),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('New package'),
                        )
                      : null,
                ),
                if (snapshot.connectionState != ConnectionState.done)
                  const LinearProgressIndicator()
                else if (snapshot.hasError)
                  const Text('Could not load packages. Tap Refresh to retry.')
                else if (packages.isEmpty)
                  Text(
                    widget.vendor
                        ? 'You haven’t saved a package yet.'
                        : 'No wedding packages are available yet.',
                  ),
                for (final package in packages)
                  _MarketplaceCard(
                    key: PageStorageKey('package-${package.id}'),
                    title: package.title,
                    subtitle: package.businessName,
                    lines: [
                      _money(package.price),
                      if (package.displayTier case final tier?)
                        '${tier.label} budget · ${tier.style}',
                      if (package.venue case final venue?)
                        '${venue.name} · ${venue.area}',
                      if ((widget.vendor || widget.admin) &&
                          package.venue != null)
                        package.venue!.phone,
                      ...package.serviceProviders.values,
                      if (widget.vendor || widget.admin)
                        package.published
                            ? 'Published'
                            : package.templateKey == null
                            ? 'Unpublished'
                            : 'Draft',
                    ],
                    details: package.description,
                    action: widget.vendor
                        ? OutlinedButton(
                            onPressed: () => _openPackageForm(package: package),
                            child: const Text('Edit package'),
                          )
                        : widget.admin
                        ? null
                        : ElevatedButton(
                            onPressed: () => _order(package),
                            child: const Text('Request booking'),
                          ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class WeddingAdminPackagesSection extends StatelessWidget {
  const WeddingAdminPackagesSection({
    super.key,
    this.repository = const WeddingMarketplaceRepository(),
  });

  final WeddingMarketplaceRepository repository;

  @override
  Widget build(BuildContext context) => _PackageSection(
    vendor: false,
    admin: true,
    repository: repository,
    onOrderPlaced: () {},
  );
}

class WeddingOrdersSection extends StatefulWidget {
  const WeddingOrdersSection({
    super.key,
    this.vendor = false,
    this.admin = false,
    this.requestId,
    this.repository = const WeddingMarketplaceRepository(),
  });

  final bool vendor;
  final bool admin;
  final String? requestId;
  final WeddingMarketplaceRepository repository;

  @override
  State<WeddingOrdersSection> createState() => _WeddingOrdersSectionState();
}

class _WeddingOrdersSectionState extends State<WeddingOrdersSection> {
  late Future<List<WeddingPackageOrder>> _orders = _load();
  final Set<String> _confirming = {};

  Future<List<WeddingPackageOrder>> _load() =>
      widget.repository.listOrders(confirmedOnly: widget.admin);

  void _refresh() {
    final orders = _load();
    setState(() {
      _orders = orders;
    });
  }

  void _openFinances(WeddingPackageOrder order) {
    final role = widget.admin
        ? WeddingAccountRole.admin
        : widget.vendor
        ? WeddingAccountRole.vendor
        : WeddingAccountRole.client;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => WeddingOrderFinanceScreen(order: order, role: role),
      ),
    );
  }

  Future<void> _confirm(WeddingPackageOrder order) async {
    setState(() => _confirming.add(order.id));
    try {
      await widget.repository.confirmOrder(order.id);
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Order confirmed. The client and Admin Panel can now see the update.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not confirm the order. Refresh or try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _confirming.remove(order.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.admin
        ? 'Vendor-confirmed orders'
        : widget.vendor
        ? 'Incoming orders'
        : widget.requestId != null
        ? 'Request details'
        : 'Your orders';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(title: title, onRefresh: _refresh),
        const SizedBox(height: 8),
        FutureBuilder<List<WeddingPackageOrder>>(
          future: _orders,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return const Text('Could not load orders. Tap Refresh to retry.');
            }
            final orders = snapshot.requireData
                .where(
                  (order) =>
                      widget.requestId == null || order.id == widget.requestId,
                )
                .toList();
            if (orders.isEmpty) {
              return Text(
                widget.admin
                    ? 'No vendors have confirmed an order yet.'
                    : widget.requestId != null
                    ? 'This wedding request is unavailable.'
                    : 'No orders yet.',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final order in orders)
                  _MarketplaceCard(
                    key: PageStorageKey('order-${order.id}'),
                    title: order.packageTitle,
                    subtitle: order.businessName,
                    lines: [
                      '${_date(order.eventDate)} · ${_money(order.price)}',
                      if (widget.vendor || widget.admin)
                        'Client: ${order.clientName}',
                      if (order.venue case final venue?)
                        '${venue.name} · ${venue.area} · ${venue.phone}',
                      ...order.serviceProviders.values,
                      if (order.notes.isNotEmpty) order.notes,
                      if (order.confirmedAt case final confirmed?)
                        'Vendor confirmed · ${_date(confirmed.toLocal())}'
                      else
                        'Awaiting vendor confirmation',
                      'Order ${order.id}',
                    ],
                    details: order.packageDescription,
                    action: order.isConfirmed
                        ? OutlinedButton(
                            onPressed: () => _openFinances(order),
                            child: Text(
                              widget.vendor
                                  ? 'View settlement'
                                  : 'View payments',
                            ),
                          )
                        : widget.vendor
                        ? ElevatedButton(
                            onPressed: _confirming.contains(order.id)
                                ? null
                                : () => _confirm(order),
                            child: Text(
                              _confirming.contains(order.id)
                                  ? 'Confirming…'
                                  : 'Confirm order',
                            ),
                          )
                        : null,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.onRefresh,
    this.action,
  });
  final String title;
  final VoidCallback onRefresh;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 20),
        ),
      ),
      ?action,
      IconButton(
        onPressed: onRefresh,
        tooltip: 'Refresh $title',
        icon: const Icon(Icons.refresh_rounded),
      ),
    ],
  );
}

class _MarketplaceCard extends StatelessWidget {
  const _MarketplaceCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.lines,
    this.details,
    this.action,
  });

  final String title;
  final String subtitle;
  final List<String> lines;
  final String? details;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: StudioTheme.card(
      fill: StudioTheme.weddingSurface,
      outline: StudioTheme.weddingBorder,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 17),
        ),
        Text(
          subtitle,
          style: StudioTheme.body(StudioTheme.weddingAccent, size: 13),
        ),
        const SizedBox(height: 6),
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              line,
              style: StudioTheme.body(StudioTheme.weddingMuted, size: 12),
            ),
          ),
        if (details case final description?)
          _PackageInclusions(description: description),
        if (action != null) ...[const SizedBox(height: 6), action!],
      ],
    ),
  );
}

class _PackageInclusions extends StatelessWidget {
  const _PackageInclusions({required this.description});

  final String description;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    childrenPadding: const EdgeInsets.only(bottom: 10),
    title: const Text('Package inclusions'),
    children: [
      for (final item in description.split('\n'))
        if (item.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check_rounded, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(item)),
              ],
            ),
          ),
    ],
  );
}

class _PackageEditor extends StatefulWidget {
  const _PackageEditor({
    required this.repository,
    this.package,
    this.template,
    this.businessName,
    this.suggestedVenue,
  });

  final WeddingMarketplaceRepository repository;
  final WeddingVendorPackage? package;
  final WeddingPackageTemplate? template;
  final String? businessName;
  final WeddingPackageVenue? suggestedVenue;

  @override
  State<_PackageEditor> createState() => _PackageEditorState();
}

class _PackageEditorState extends State<_PackageEditor> {
  final _form = GlobalKey<FormState>();
  String? get _templateKey =>
      widget.package?.templateKey ?? widget.template?.name;

  late final _business = TextEditingController(
    text: widget.package?.businessName ?? widget.businessName,
  );
  late final _title = TextEditingController(
    text: widget.package?.title ?? widget.template?.title,
  );
  late final _description = TextEditingController(
    text: widget.package?.description ?? widget.template?.description,
  );
  WeddingPackageVenue? get _startingVenue =>
      widget.package?.venue ?? widget.suggestedVenue;
  late final _venue = TextEditingController(text: _startingVenue?.name);
  late final _area = TextEditingController(text: _startingVenue?.area);
  late final _phone = TextEditingController(text: _startingVenue?.phone);
  late Future<List<WeddingVendorListing>> _directory = widget.repository
      .listSylhetVendors();
  late final Map<String, String> _serviceProviders = {
    ...?widget.package?.serviceProviders,
  };
  WeddingManagerStep _step = WeddingManagerStep.details;

  late final _price = TextEditingController(
    text: (widget.package?.price ?? widget.template?.suggestedPrice)
        ?.toStringAsFixed(2),
  );
  late final _id = widget.package?.id ?? const Uuid().v4();
  late bool _published = widget.package?.published ?? _templateKey == null;
  late WeddingPackageBudgetTier _budgetTier =
      widget.package?.budgetTier ?? WeddingPackageBudgetTier.medium;
  late final Set<WeddingVendorCategory> _includedCategories = {
    ...?widget.package?.includedCategories,
  };
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _business.dispose();
    _title.dispose();
    _description.dispose();
    _venue.dispose();
    _area.dispose();
    _phone.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_templateKey == null) {
      if (!_form.currentState!.validate()) return;
    } else if (_missingStep() case final step?) {
      setState(() {
        _step = step;
        _error = 'Complete the highlighted package details before saving.';
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.savePackage(
        WeddingVendorPackage(
          id: _id,
          businessName: _business.text.trim(),
          title: _title.text.trim(),
          description: _description.text.trim(),
          price: num.parse(_price.text.trim()),
          published: _published,
          version: widget.package?.version ?? 0,
          templateKey: _templateKey,
          serviceProviders: _serviceProviders,
          budgetTier: _templateKey == null ? _budgetTier : null,
          includedCategories: _includedCategories,
          venue: _templateKey == null
              ? null
              : WeddingPackageVenue(
                  name: _venue.text.trim(),
                  area: _area.text.trim(),
                  phone: _phone.text.trim(),
                ),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = switch (error) {
          FormatException(:final message) => message,
          PostgrestException(code: '23505') =>
            'This template is already saved. Close this form and refresh your packages.',
          _ => 'Could not save the package. Try again.',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final templateKey = _templateKey;
    if (templateKey != null) {
      return _guidedEditor(WeddingPackageTemplate.values.byName(templateKey));
    }
    return AlertDialog(
      title: Text(
        widget.package == null ? 'New Wedding Package' : 'Edit Wedding Package',
      ),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(_business, 'Business name', 100),
            const SizedBox(height: 8),
            _field(_title, 'Package name', 100),
            const SizedBox(height: 8),
            _field(_description, 'What is included?', 1500, lines: 3),
            const SizedBox(height: 8),
            _priceField(),
            const SizedBox(height: 8),
            DropdownButtonFormField<WeddingPackageBudgetTier>(
              initialValue: _budgetTier,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Budget tier'),
              items: [
                for (final tier in WeddingPackageBudgetTier.values)
                  DropdownMenuItem(
                    value: tier,
                    child: Text(
                      '${tier.label} · ${tier.style}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value != null) setState(() => _budgetTier = value);
                    },
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Services covered by this price'),
              children: [
                for (final category in [
                  WeddingVendorCategory.decoration,
                  WeddingVendorCategory.catering,
                  WeddingVendorCategory.photography,
                ])
                  CheckboxListTile(
                    title: Text(category.label),
                    value: _includedCategories.contains(category),
                    onChanged: _saving
                        ? null
                        : (covered) => setState(() {
                            if (covered == true) {
                              _includedCategories.add(category);
                            } else {
                              _includedCategories.remove(category);
                            }
                          }),
                  ),
              ],
            ),
            if (widget.package != null) _publishSwitch(),
            if (_error case final error?) _errorText(error),
          ],
        ),
      ),
      actions: [_cancel(), _saveButton()],
    );
  }

  Widget _guidedEditor(WeddingPackageTemplate template) {
    final steps = WeddingManagerStep.values;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(template.title),
        scrollable: true,
        content: SizedBox(
          width: 440,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<WeddingManagerStep>(
                isExpanded: true,
                value: _step,
                onChanged: _saving
                    ? null
                    : (step) {
                        if (step != null) _goTo(step);
                      },
                items: [
                  for (final step in steps)
                    DropdownMenuItem(
                      value: step,
                      child: Text(
                        'Step ${step.number} of ${steps.length} • ${step.title}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
              LinearProgressIndicator(value: _step.number / steps.length),
              const SizedBox(height: 16),
              ..._guidedFields(template),
              if (_step != WeddingManagerStep.summary &&
                  widget.suggestedVenue != null)
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => _goTo(WeddingManagerStep.summary),
                  child: const Text('Review package'),
                ),
              if (_error case final error?) _errorText(error),
            ],
          ),
        ),
        actions: [
          _cancel(),
          if (_step.index > 0)
            TextButton(
              onPressed: _saving ? null : () => _goTo(steps[_step.index - 1]),
              child: const Text('Back'),
            ),
          if (_step == WeddingManagerStep.summary)
            _saveButton()
          else
            ElevatedButton(
              onPressed: _saving ? null : () => _goTo(steps[_step.index + 1]),
              child: const Text('Next'),
            ),
        ],
      ),
    );
  }

  List<Widget> _guidedFields(
    WeddingPackageTemplate template,
  ) => switch (_step) {
    WeddingManagerStep.details => [
      const Text(
        'Clients enter their couple details and event date when creating a wedding.',
      ),
      const SizedBox(height: 12),
      _field(_business, 'Business name', 100),
    ],
    WeddingManagerStep.venue => [
      _directoryPicker(WeddingVendorCategory.venue),
      _field(_venue, 'Venue name', 120),
      const SizedBox(height: 8),
      _field(_area, 'Venue area', 160),
      const SizedBox(height: 8),
      _field(_phone, 'Venue phone', 32, phone: true),
    ],
    WeddingManagerStep.package => [
      Text(template.guestSummary),
      _PackageInclusions(description: _description.text),
    ],
    WeddingManagerStep.decoration => [
      Text(template.services[0]),
      _directoryPicker(WeddingVendorCategory.decoration),
    ],
    WeddingManagerStep.catering => [
      Text(template.services[1]),
      _directoryPicker(WeddingVendorCategory.catering),
    ],
    WeddingManagerStep.guests => [
      Text(
        'Capacity included: up to ${template.guestLimit} guests. The client enters the guest list in Wedding Manager.',
      ),
    ],
    WeddingManagerStep.photography => [
      Text(template.services[2]),
      _directoryPicker(WeddingVendorCategory.photography),
    ],
    WeddingManagerStep.entertainment => [Text(template.services[3])],
    WeddingManagerStep.checklist => [
      const Text(
        'Confirm the venue, event schedule, guest count and service arrangements before accepting a request.',
      ),
    ],
    WeddingManagerStep.budget => [_priceField()],
    WeddingManagerStep.invitation => [Text(template.services[4])],
    WeddingManagerStep.payment => [
      const Text(
        'The client submits payment after you confirm the order. Admin verifies the payment and records vendor payouts.',
      ),
    ],
    WeddingManagerStep.summary => [
      Text(_business.text),
      if (_venue.text.isNotEmpty) Text('${_venue.text} · ${_area.text}'),
      if (num.tryParse(_price.text) case final price?) Text(_money(price)),
      for (final entry in _serviceProviders.entries)
        Text(
          '${WeddingVendorCategory.values.byName(entry.key).label} · ${entry.value}',
        ),
      _PackageInclusions(description: _description.text),
      _publishSwitch(),
    ],
  };

  void _goTo(WeddingManagerStep step) => setState(() {
    _step = step;
    _error = null;
  });

  WeddingManagerStep? _missingStep() {
    if (_business.text.trim().isEmpty) return WeddingManagerStep.details;
    if (_venue.text.trim().isEmpty ||
        _area.text.trim().isEmpty ||
        !_isPhone(_phone.text.trim())) {
      return WeddingManagerStep.venue;
    }
    if (!_isPrice(_price.text.trim())) return WeddingManagerStep.budget;
    return null;
  }

  bool _isPhone(String value) =>
      RegExp(r'^\+?[0-9() -]{7,32}$').hasMatch(value) &&
      RegExp(r'^\d{7,15}$').hasMatch(value.replaceAll(RegExp(r'\D'), ''));

  bool _isPrice(String value) =>
      RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(value) && num.parse(value) > 0;

  Widget _priceField() => TextFormField(
    controller: _price,
    enabled: !_saving,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: const InputDecoration(labelText: 'Price (BDT)'),
    validator: (text) => _isPrice(text?.trim() ?? '')
        ? null
        : 'Enter a positive amount with up to two decimal places.',
  );

  Widget _publishSwitch() => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: const Text('Published'),
    subtitle: _templateKey == null
        ? null
        : const Text(
            'Confirm you can provide the listed venue and services at this price.',
          ),
    value: _published,
    onChanged: _saving ? null : (value) => setState(() => _published = value),
  );

  Widget _errorText(String error) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      error,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  Widget _cancel() => TextButton(
    onPressed: _saving ? null : () => Navigator.pop(context),
    child: const Text('Cancel'),
  );

  Widget _saveButton() => ElevatedButton(
    onPressed: _saving ? null : _save,
    child: Text(
      _saving
          ? 'Saving…'
          : widget.package != null
          ? 'Save changes'
          : _published
          ? 'Publish package'
          : 'Save draft',
    ),
  );

  Widget _directoryPicker(WeddingVendorCategory category) {
    final venueStep = category == WeddingVendorCategory.venue;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: FutureBuilder<List<WeddingVendorListing>>(
        future: _directory,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          final listings =
              snapshot.data
                  ?.where(
                    (row) =>
                        row.category == category && !row.additionalOffering,
                  )
                  .toList() ??
              [];
          if (listings.isEmpty) {
            return TextButton(
              onPressed: _saving
                  ? null
                  : () => setState(() {
                      _directory = widget.repository.listSylhetVendors();
                    }),
              child: const Text('Retry Sylhet directory'),
            );
          }
          final saved = _serviceProviders[category.name];
          return DropdownButtonFormField<String>(
            key: ValueKey(category),
            isExpanded: true,
            initialValue: listings.any((row) => row.name == saved)
                ? saved
                : null,
            decoration: InputDecoration(
              labelText: venueStep
                  ? 'Choose a Sylhet venue'
                  : 'Sylhet service provider',
            ),
            items: [
              if (!venueStep)
                const DropdownMenuItem(
                  value: '',
                  child: Text('Provided by my business'),
                ),
              for (final listing in listings)
                DropdownMenuItem(
                  value: listing.name,
                  child: Text(listing.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: _saving
                ? null
                : (name) {
                    if (name == null) return;
                    if (venueStep) {
                      final venue = listings.singleWhere(
                        (row) => row.name == name,
                      );
                      _venue.text = venue.name;
                      _area.text = venue.location;
                      _phone.text = venue.phone;
                    } else if (name.isEmpty) {
                      _serviceProviders.remove(category.name);
                    } else {
                      _serviceProviders[category.name] = name;
                    }
                  },
          );
        },
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    int limit, {
    int lines = 1,
    bool phone = false,
  }) => TextFormField(
    controller: controller,
    enabled: !_saving,
    maxLength: limit,
    maxLines: lines,
    keyboardType: phone ? TextInputType.phone : null,
    decoration: InputDecoration(labelText: label, counterText: ''),
    validator: (text) {
      final value = (text ?? '').trim();
      if (value.isEmpty) return 'Enter ${label.toLowerCase()}.';
      if (phone && !_isPhone(value)) {
        return 'Enter a valid venue phone number.';
      }
      return null;
    },
  );
}

class _OrderForm extends StatefulWidget {
  const _OrderForm({required this.repository, required this.package});

  final WeddingMarketplaceRepository repository;
  final WeddingVendorPackage package;

  @override
  State<_OrderForm> createState() => _OrderFormState();
}

class _OrderFormState extends State<_OrderForm> {
  final _notes = TextEditingController();
  final _requestId = const Uuid().v4();
  DateTime? _eventDate;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      firstDate: today,
      initialDate: _eventDate ?? today,
      lastDate: DateTime(today.year + 5, 12, 31),
    );
    if (mounted && selected != null) setState(() => _eventDate = selected);
  }

  Future<void> _place() async {
    final date = _eventDate;
    if (date == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.repository.placeOrder(
        requestId: _requestId,
        package: widget.package,
        eventDate: date,
        notes: _notes.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error is PostgrestException && error.code == 'P0001'
            ? error.message
            : 'Could not submit the booking request. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.package.title),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${widget.package.businessName} · ${_money(widget.package.price)}',
        ),
        if (widget.package.venue case final venue?)
          Text('${venue.name} · ${venue.area}'),
        _PackageInclusions(description: widget.package.description),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _submitting ? null : _pickDate,
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(
            _eventDate == null ? 'Choose event date' : _date(_eventDate!),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _notes,
          enabled: !_submitting,
          maxLines: 3,
          maxLength: 1000,
          decoration: const InputDecoration(
            labelText: 'Notes for the vendor (optional)',
          ),
        ),
        if (_error case final error?)
          Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: _submitting ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      ElevatedButton(
        onPressed: _submitting || _eventDate == null ? null : _place,
        child: Text(_submitting ? 'Submitting…' : 'Send booking request'),
      ),
    ],
  );
}
