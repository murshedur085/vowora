import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/studio_theme.dart';
import '../../models/wedding_manager_catalog.dart';
import '../../models/wedding_booking_model.dart';
import '../../models/wedding_marketplace.dart';
import '../../models/wedding_package_template.dart';
import '../../models/wedding_vendor_listing.dart';
import '../../providers/wedding_wizard_provider.dart';
import '../../widgets/wedding_vendor_photo.dart';
import 'wedding_budget_status.dart';

class PackageSelectionStepView extends StatefulWidget {
  const PackageSelectionStepView({super.key});

  @override
  State<PackageSelectionStepView> createState() =>
      _PackageSelectionStepViewState();
}

class _PackageSelectionStepViewState extends State<PackageSelectionStepView> {
  WeddingPackageBudgetTier? _tier;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeddingWizardProvider>();
    final selected = provider.marketplacePackage;
    final ordered =
        provider.booking.packageOrderId != null ||
        provider.booking.requiresDashboardPayment;

    return FutureBuilder<List<WeddingVendorPackage>>(
      future: ordered && selected != null ? null : provider.loadPackages(),
      builder: (context, snapshot) {
        final published = snapshot.data ?? const <WeddingVendorPackage>[];
        final packages =
            ordered && selected != null
                  ? [selected]
                  : published
                        .where(
                          (package) =>
                              _tier == null || package.displayTier == _tier,
                        )
                        .toList()
              ..sort((left, right) => left.price.compareTo(right.price));
        final ready =
            snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError;

        return Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    sliver: SliverList.list(
                      children: [
                        Text(
                          'Step 3: Package Selection',
                          style: StudioTheme.heading(
                            StudioTheme.weddingInk,
                            size: 23,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ordered
                              ? 'Your package request has been sent.'
                              : 'Compare what each package covers and how it fits your wedding budget.',
                        ),
                        const SizedBox(height: 14),
                        WeddingBudgetStatus(provider: provider),
                        if (!ordered) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Budget tiers',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Refresh published packages',
                                icon: const Icon(Icons.refresh_rounded),
                                onPressed: () => setState(() {
                                  provider.loadPackages(refresh: true);
                                }),
                              ),
                            ],
                          ),
                          Text(
                            'Planned guests: ${provider.booking.expectedGuestCount}',
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              _tierChip(
                                'All',
                                null,
                                ready ? published.length : null,
                              ),
                              for (final tier
                                  in WeddingPackageBudgetTier.values)
                                _tierChip(
                                  tier.label,
                                  tier,
                                  ready
                                      ? published
                                            .where(
                                              (package) =>
                                                  package.displayTier == tier,
                                            )
                                            .length
                                      : null,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: packages.isNotEmpty
                        ? SliverList.builder(
                            itemCount: packages.length,
                            itemBuilder: (context, index) {
                              final package = packages[index];
                              return _PublishedPackageCard(
                                key: ValueKey(package.id),
                                package: package,
                                booking: provider.booking,
                                directory: package.venue == null
                                    ? null
                                    : provider.loadDirectory(),
                                selected:
                                    selected?.id == package.id &&
                                    selected?.version == package.version,
                                onEditGuests: ordered
                                    ? null
                                    : () => _editGuests(provider),
                                onSelect: ordered
                                    ? null
                                    : () => provider.selectPackage(
                                        marketplaceOption(package),
                                      ),
                                onUnselect: ordered
                                    ? null
                                    : () => provider.selectPackage(null),
                              );
                            },
                          )
                        : SliverToBoxAdapter(
                            child: _catalogStatus(
                              context,
                              provider: provider,
                              loading:
                                  snapshot.connectionState ==
                                  ConnectionState.waiting,
                              failed: snapshot.hasError,
                              hasPublished: published.isNotEmpty,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!ordered && selected != null)
                    TextButton(
                      onPressed: () {
                        provider.selectPackage(null);
                        provider.setStep(4);
                      },
                      child: const Text('Continue with individual vendors'),
                    ),
                  ElevatedButton(
                    onPressed:
                        ordered || _fitsGuestCount(provider.booking, selected)
                        ? () => provider.setStep(
                            ordered
                                ? 12
                                : provider.usesCompletePackage
                                ? 11
                                : 4,
                          )
                        : null,
                    child: Text(
                      selected == null
                          ? 'Continue with individual vendors'
                          : 'Continue',
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editGuests(WeddingWizardProvider provider) async {
    final booking = provider.booking;
    final count = await showDialog<int>(
      context: context,
      builder: (_) =>
          _PackageGuestCountDialog(current: booking.expectedGuestCount),
    );
    if (!mounted || count == null || !identical(provider.booking, booking)) {
      return;
    }
    provider.selectCateringPackage(
      booking.selectedCateringPackage,
      count,
      booking.specialFoodRequirements,
    );
  }

  Widget _tierChip(String label, WeddingPackageBudgetTier? tier, int? count) =>
      ChoiceChip(
        label: Text(label),
        avatar: count == null
            ? null
            : Text('$count', style: const TextStyle(fontSize: 11)),
        showCheckmark: false,
        selected: _tier == tier,
        onSelected: (_) => setState(() => _tier = tier),
      );

  Widget _catalogStatus(
    BuildContext context, {
    required WeddingWizardProvider provider,
    required bool loading,
    required bool failed,
    required bool hasPublished,
  }) {
    if (loading) {
      return const _PackageNotice(
        icon: Icons.inventory_2_outlined,
        title: 'Loading published packages',
        action: LinearProgressIndicator(),
      );
    }
    if (failed) {
      return _PackageNotice(
        icon: Icons.cloud_off_outlined,
        title: 'Couldn’t load packages',
        action: TextButton(
          onPressed: () => setState(() => provider.loadPackages(refresh: true)),
          child: const Text('Retry'),
        ),
      );
    }
    final tier = _tier;
    return _PackageNotice(
      icon: Icons.inventory_2_outlined,
      title: tier == null
          ? 'Packages are awaiting publication'
          : 'No ${tier.label.toLowerCase()}-tier packages yet',
      detail: tier == null
          ? 'You can continue by choosing individual Sylhet vendors.'
          : 'Packages appear here when a vendor publishes an offer in this tier.',
      action: hasPublished
          ? TextButton(
              onPressed: () => setState(() => _tier = null),
              child: const Text('View all published packages'),
            )
          : null,
    );
  }
}

class _PackageNotice extends StatelessWidget {
  const _PackageNotice({
    required this.icon,
    required this.title,
    this.detail,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    decoration: StudioTheme.card(
      fill: StudioTheme.weddingSurface,
      outline: StudioTheme.weddingBorder,
    ),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: StudioTheme.weddingAccent),
        const SizedBox(height: 8),
        Text(
          title,
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 17),
        ),
        if (detail case final message?) ...[
          const SizedBox(height: 4),
          Text(message),
        ],
        if (action case final widget?) ...[const SizedBox(height: 8), widget],
      ],
    ),
  );
}

class _PublishedPackageCard extends StatelessWidget {
  const _PublishedPackageCard({
    super.key,
    required this.package,
    required this.booking,
    required this.directory,
    required this.selected,
    this.onEditGuests,
    this.onUnselect,
    this.onSelect,
  });

  final WeddingVendorPackage package;
  final WeddingBookingModel booking;
  final Future<List<WeddingVendorListing>>? directory;
  final bool selected;
  final VoidCallback? onSelect;
  final VoidCallback? onEditGuests;
  final VoidCallback? onUnselect;

  @override
  Widget build(BuildContext context) {
    final estimate = booking.estimateWithPackage(package);
    final extras = estimate - package.price;
    final template = _templateFor(package);
    final tooManyGuests =
        onEditGuests != null && !_fitsGuestCount(booking, package);
    final venueName = package.venue?.name.trim().toLowerCase();
    final heading = StudioTheme.heading(StudioTheme.weddingInk, size: 20);
    final covered = package.includedCategories
        .map((category) => category.label)
        .join(' · ');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: selected ? StudioTheme.weddingTint : StudioTheme.weddingSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StudioTheme.cardRadius),
        side: BorderSide(
          color: selected
              ? StudioTheme.weddingAccent
              : StudioTheme.weddingBorder,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (venueName != null)
              FutureBuilder<List<WeddingVendorListing>>(
                future: directory,
                builder: (context, snapshot) {
                  final venue = snapshot.data
                      ?.where(
                        (listing) =>
                            listing.category == WeddingVendorCategory.venue &&
                            listing.name.trim().toLowerCase() == venueName,
                      )
                      .firstOrNull;
                  return venue == null
                      ? const SizedBox.shrink()
                      : WeddingVendorPhoto(listing: venue);
                },
              ),
            if (package.displayTier case final tier?)
              Text(
                '${tier.label} budget · ${tier.style}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            Text(package.title, style: heading),
            Text(package.businessName),
            if (package.venue case final venue?)
              Text('${venue.name} · ${venue.area}'),
            if (template != null) Text(template.guestSummary),
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: StudioTheme.card(
                fill: StudioTheme.weddingCanvas,
                outline: StudioTheme.weddingBorder,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PriceRow(label: 'Package price', amount: package.price),
                    if (extras > 0.001)
                      _PriceRow(label: 'Other selections', amount: extras),
                    const Divider(height: 14),
                    _PriceRow(
                      label: 'Estimated wedding total',
                      amount: estimate,
                      emphasized: true,
                    ),
                    if (booking.hasBudgetLimit)
                      Text(
                        weddingBudgetImpact(booking, estimate),
                        style: TextStyle(
                          color: booking.budgetDifference(estimate) < 0
                              ? Theme.of(context).colorScheme.error
                              : StudioTheme.weddingAccent,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (tooManyGuests)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Your plan has ${booking.expectedGuestCount} guests. This package covers up to ${template!.guestLimit}.',
                ),
              ),
            ExpansionTile(
              key: ValueKey((package.id, selected)),
              initiallyExpanded: selected,
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 10),
              title: const Text('Package inclusions'),
              subtitle: Text(
                template != null
                    ? 'Venue · Decoration · Catering · Photography'
                    : covered.isEmpty
                    ? 'View the vendor’s package details'
                    : covered,
              ),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in package.description.split('\n'))
                  if (entry.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: StudioTheme.weddingAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(entry)),
                        ],
                      ),
                    ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: selected
                    ? onUnselect
                    : tooManyGuests
                    ? onEditGuests
                    : onSelect,
                icon: Icon(
                  selected
                      ? Icons.remove_circle_outline
                      : tooManyGuests
                      ? Icons.groups_outlined
                      : Icons.add_circle_outline,
                ),
                label: Text(
                  selected
                      ? (onUnselect == null ? 'Selected' : 'Unselect package')
                      : tooManyGuests
                      ? 'Edit guest count'
                      : 'Select package',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.amount,
    this.emphasized = false,
  });

  final String label;
  final num amount;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(context).textTheme.titleSmall
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              weddingBdt(amount),
              textAlign: TextAlign.end,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

class _PackageGuestCountDialog extends StatefulWidget {
  const _PackageGuestCountDialog({required this.current});

  final int current;

  @override
  State<_PackageGuestCountDialog> createState() =>
      _PackageGuestCountDialogState();
}

class _PackageGuestCountDialogState extends State<_PackageGuestCountDialog> {
  final _form = GlobalKey<FormState>();
  late final _guests = TextEditingController(text: widget.current.toString());

  @override
  void dispose() {
    _guests.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Wedding guest count'),
    scrollable: true,
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _guests,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Expected guests'),
        validator: (value) {
          final count = int.tryParse(value?.trim() ?? '');
          return count == null || count <= 0 || count > 2147483647
              ? 'Enter a valid number of guests.'
              : null;
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, int.parse(_guests.text.trim()));
          }
        },
        child: const Text('Update guests'),
      ),
    ],
  );
}

bool _fitsGuestCount(
  WeddingBookingModel booking,
  WeddingVendorPackage? package,
) {
  final limit = _templateFor(package)?.guestLimit;
  return limit == null || booking.expectedGuestCount <= limit;
}

WeddingPackageTemplate? _templateFor(WeddingVendorPackage? package) =>
    WeddingPackageTemplate.values
        .where((item) => item.name == package?.templateKey)
        .firstOrNull;

String? weddingPackageEntertainment(WeddingVendorPackage? package) {
  return _templateFor(package)?.services[3];
}
