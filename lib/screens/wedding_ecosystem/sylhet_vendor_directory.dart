import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/studio_theme.dart';
import '../../models/wedding_vendor_listing.dart';
import '../../services/wedding_marketplace_repository.dart';
import '../../widgets/wedding_vendor_photo.dart';

class SylhetVendorDirectory extends StatefulWidget {
  const SylhetVendorDirectory({super.key, required this.repository});

  final WeddingMarketplaceRepository repository;

  @override
  State<SylhetVendorDirectory> createState() => _SylhetVendorDirectoryState();
}

class _SylhetVendorDirectoryState extends State<SylhetVendorDirectory> {
  WeddingVendorCategory _category = WeddingVendorCategory.venue;
  late Future<List<WeddingVendorListing>> _listings = widget.repository
      .listSylhetVendors();

  void _refresh() {
    final next = widget.repository.listSylhetVendors();
    setState(() {
      _listings = next;
    });
  }

  @override
  Widget build(BuildContext context) => CustomScrollView(
    key: const PageStorageKey('sylhet-directory'),
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        sliver: SliverList.list(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Sylhet vendors',
                    style: StudioTheme.heading(
                      StudioTheme.weddingInk,
                      size: 22,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh Sylhet vendors',
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const Text('Contact vendors for current quotes and availability.'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [
                for (final category in WeddingVendorCategory.values)
                  ChoiceChip(
                    label: Text(category.label),
                    selected: category == _category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
          ],
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        sliver: FutureBuilder<List<WeddingVendorListing>>(
          future: _listings,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SliverToBoxAdapter(child: LinearProgressIndicator());
            }
            if (snapshot.hasError) {
              return const SliverToBoxAdapter(
                child: Text(
                  'Could not load the directory. Tap Refresh to try again.',
                ),
              );
            }
            final matches = snapshot.requireData
                .where(
                  (vendor) =>
                      vendor.category == _category &&
                      !vendor.additionalOffering,
                )
                .toList();
            if (matches.isEmpty) {
              return const SliverToBoxAdapter(
                child: Text('No listings in this category yet.'),
              );
            }
            return SliverList.builder(
              itemCount: matches.length,
              itemBuilder: (context, index) =>
                  _VendorListingCard(vendor: matches[index]),
            );
          },
        ),
      ),
    ],
  );
}

class _VendorListingCard extends StatelessWidget {
  const _VendorListingCard({required this.vendor});

  final WeddingVendorListing vendor;

  Future<void> _openSource(BuildContext context, Uri source) async {
    if (source.scheme == 'https' && source.host.isNotEmpty) {
      try {
        if (await launchUrl(source, mode: LaunchMode.externalApplication)) {
          return;
        }
      } catch (_) {
        // Fall back to a selectable link on platforms without a URL handler.
      }
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Source link'),
        content: SelectableText(source.toString()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final price = NumberFormat.currency(
      locale: 'en',
      symbol: '৳',
      decimalDigits: 0,
    ).format(vendor.price);
    final sourceLabel = switch (vendor.sourceType) {
      'official' => 'Business website',
      'business_profile' => 'Public business profile',
      _ => 'Third-party listing',
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: StudioTheme.card(
        fill: StudioTheme.weddingSurface,
        outline: StudioTheme.weddingBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WeddingVendorPhoto(listing: vendor),
          Text(
            vendor.name,
            style: StudioTheme.heading(StudioTheme.weddingInk, size: 18),
          ),
          Text(
            vendor.location,
            style: StudioTheme.body(StudioTheme.weddingMuted, size: 12),
          ),
          const SizedBox(height: 6),
          Text(vendor.description),
          const SizedBox(height: 10),
          Text(
            '${vendor.estimated ? 'Planning estimate' : 'Published price'} · $price',
            style: StudioTheme.body(
              StudioTheme.weddingAccent,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
          Text(
            vendor.priceScope,
            style: StudioTheme.body(StudioTheme.weddingMuted, size: 12),
          ),
          const SizedBox(height: 6),
          SelectableText(vendor.phone),
          Text(
            'Source checked ${DateFormat.yMMMd().format(vendor.checkedOn)}',
            style: StudioTheme.body(StudioTheme.weddingMuted, size: 11),
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => _openSource(context, vendor.source),
                icon: const Icon(Icons.open_in_new_rounded, size: 15),
                label: Text(sourceLabel),
              ),
              if (vendor.contactSource case final contactSource?)
                TextButton(
                  onPressed: () => _openSource(context, contactSource),
                  child: const Text('Contact source'),
                ),
              if (vendor.photoSource case final photoSource?
                  when photoSource != vendor.source &&
                      photoSource != vendor.contactSource)
                TextButton(
                  onPressed: () => _openSource(context, photoSource),
                  child: const Text('Photo source'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
