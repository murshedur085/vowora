import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/studio_theme.dart';
import '../../models/wedding_manager_step.dart';
import '../../models/wedding_vendor_listing.dart';
import '../../providers/wedding_wizard_provider.dart';
import '../../models/wedding_booking_model.dart';
import '../../widgets/wedding_vendor_photo.dart';
import 'wedding_budget_status.dart';

class WeddingVendorChoiceStep extends StatefulWidget {
  const WeddingVendorChoiceStep({
    super.key,
    required this.step,
    required this.category,
  });

  final WeddingManagerStep step;
  final WeddingVendorCategory category;

  @override
  State<WeddingVendorChoiceStep> createState() =>
      _WeddingVendorChoiceStepState();
}

class _WeddingVendorChoiceStepState extends State<WeddingVendorChoiceStep> {
  late final TextEditingController _notes;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _notes = TextEditingController(
      text: context
          .read<WeddingWizardProvider>()
          .booking
          .specialFoodRequirements,
    );
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeddingWizardProvider>();
    final booking = provider.booking;
    final selected = switch (widget.category) {
      WeddingVendorCategory.venue => booking.selectedVenue?.listing,
      WeddingVendorCategory.catering =>
        booking.selectedCateringPackage?.listing,
      WeddingVendorCategory.decoration =>
        booking.selectedDecorations.firstOrNull?.listing,
      WeddingVendorCategory.photography =>
        booking.selectedMediaServices.firstOrNull?.listing,
    };
    final bundle = provider.marketplacePackage;
    final hasBundleVenue =
        widget.category == WeddingVendorCategory.venue && bundle?.venue != null;
    final included = bundle?.covers(widget.category) == true;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          sliver: SliverList.list(
            children: [
              Text(
                'Step ${widget.step.number}: ${widget.step.title}',
                style: StudioTheme.heading(StudioTheme.weddingInk, size: 23),
              ),
              const SizedBox(height: 8),
              WeddingBudgetStatus(provider: provider),
              const SizedBox(height: 12),
              if (included)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(
                      hasBundleVenue ? bundle!.venue!.name : bundle!.title,
                    ),
                    subtitle: Text(
                      hasBundleVenue
                          ? '${bundle.venue!.area} · Included in package'
                          : bundle.serviceProviders[widget.category.name] ??
                                'Included in your selected package',
                    ),
                  ),
                )
              else ...[
                const Text(
                  'Choose a Sylhet provider for your plan. Confirm the quote and date with the business.',
                ),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    labelText: 'Search by business or area',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        if (!included)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: FutureBuilder<List<WeddingVendorListing>>(
              future: provider.loadDirectory(),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const SliverToBoxAdapter(
                    child: LinearProgressIndicator(),
                  );
                }
                if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                    child: ListTile(
                      title: const Text(
                        'Could not load the Sylhet vendor directory.',
                      ),
                      trailing: TextButton(
                        onPressed: () => setState(() {
                          provider.loadDirectory(refresh: true);
                        }),
                        child: const Text('Retry'),
                      ),
                    ),
                  );
                }
                final catalog = snapshot.requireData;
                final matches = catalog
                    .where(
                      (item) =>
                          item.category == widget.category &&
                          !item.additionalOffering &&
                          '${item.name} ${item.location}'
                              .toLowerCase()
                              .contains(_query),
                    )
                    .toList();
                if (matches.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Text('No providers found.'),
                  );
                }
                return SliverList.builder(
                  itemCount: matches.length,
                  itemBuilder: (context, index) {
                    final item = matches[index];
                    return _ChoiceCard(
                      key: ValueKey(item.id),
                      listing: selected?.name == item.name ? selected! : item,
                      booking: booking,
                      selected: item.name == selected?.name,
                      offerings:
                          [
                            item,
                            ...catalog.where(
                              (offer) =>
                                  offer.additionalOffering &&
                                  offer.category == item.category &&
                                  offer.name == item.name,
                            ),
                          ]..sort(
                            (first, second) =>
                                first.price.compareTo(second.price),
                          ),
                      onSelect: () => provider.chooseDirectoryVendor(item),
                      onOfferSelected: provider.chooseDirectoryVendor,
                    );
                  },
                );
              },
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          sliver: SliverList.list(
            children: [
              if (!included && selected != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () =>
                        provider.clearDirectoryVendor(widget.category),
                    child: const Text('Clear selection'),
                  ),
                ),
              if (widget.category == WeddingVendorCategory.catering) ...[
                const SizedBox(height: 16),
                Text('Expected guests: ${booking.expectedGuestCount}'),
                const SizedBox(height: 8),
                TextField(
                  controller: _notes,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    labelText: 'Dietary requirements',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  if (widget.category == WeddingVendorCategory.catering) {
                    provider.selectCateringPackage(
                      booking.selectedCateringPackage,
                      booking.expectedGuestCount,
                      _notes.text.trim(),
                    );
                  }
                  provider.setStep(widget.step.number + 1);
                },
                child: Text(
                  included || selected != null ? 'Continue' : 'Choose later',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    super.key,
    required this.listing,
    required this.booking,
    required this.selected,
    required this.onSelect,
    required this.offerings,
    required this.onOfferSelected,
  });

  final WeddingVendorListing listing;
  final WeddingBookingModel booking;
  final bool selected;
  final VoidCallback onSelect;
  final List<WeddingVendorListing> offerings;
  final ValueChanged<WeddingVendorListing> onOfferSelected;

  Future<void> _openSource(BuildContext context, Uri source) async {
    try {
      if (await launchUrl(source)) return;
    } catch (_) {
      // Keep the card usable if the platform cannot open links.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the vendor source.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = listing.estimateForGuests(booking.expectedGuestCount);
    final projected = booking.estimateWithVendor(listing);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: selected ? StudioTheme.weddingTint : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WeddingVendorPhoto(listing: listing),
            Text(
              listing.name,
              style: StudioTheme.heading(StudioTheme.weddingInk, size: 18),
            ),
            Text(listing.location),
            const SizedBox(height: 6),
            Text(listing.description),
            const SizedBox(height: 6),
            Text(
              '${listing.estimated ? 'Budget estimate' : 'Published price'} · ${weddingBdt(listing.price)}${listing.pricedPerGuest ? ' per guest' : ''}',
            ),
            Text(listing.priceScope),
            if (selected) ...[
              if (offerings.length > 1) ...[
                const SizedBox(height: 8),
                Text(
                  'Published vendor options',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final offer in offerings)
                      ChoiceChip(
                        label: Text(
                          '${offer.offerTitle ?? offer.priceScope} · ${weddingBdt(offer.price)}',
                        ),
                        selected: offer.id == listing.id,
                        onSelected: (_) => onOfferSelected(offer),
                      ),
                  ],
                ),
              ],
              if (listing.pricedPerGuest)
                Text(
                  '${booking.expectedGuestCount} guests × ${weddingBdt(listing.price)} = ${weddingBdt(subtotal)}',
                ),
              Text(
                'Wedding total ${weddingBdt(projected)} · ${weddingBudgetImpact(booking, projected)}',
                style: StudioTheme.body(StudioTheme.weddingAccent, size: 12),
              ),
            ],
            Text(listing.phone),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _openSource(context, listing.source),
                  child: const Text('Source'),
                ),
                if (listing.photoSource case final source?
                    when source != listing.source)
                  TextButton(
                    onPressed: () => _openSource(context, source),
                    child: const Text('Photo source'),
                  ),
                OutlinedButton.icon(
                  onPressed: selected ? null : onSelect,
                  icon: Icon(
                    selected ? Icons.check_circle : Icons.add_circle_outline,
                  ),
                  label: Text(selected ? 'Selected' : 'Select vendor'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
