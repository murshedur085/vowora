import 'package:flutter/material.dart';

import '../../core/theme/studio_theme.dart';
import '../../models/wedding_marketplace.dart';
import '../../services/wedding_workspace_repository.dart';
import 'wedding_workspace_banner.dart';

class WeddingVendorOverview extends StatefulWidget {
  const WeddingVendorOverview({
    super.key,
    required this.vendorName,
    this.repository = const WeddingWorkspaceRepository(),
  });

  final String vendorName;
  final WeddingWorkspaceRepository repository;

  @override
  State<WeddingVendorOverview> createState() => _WeddingVendorOverviewState();
}

class _WeddingVendorOverviewState extends State<WeddingVendorOverview> {
  late Future<Map<String, dynamic>> _summary = widget.repository.vendor();

  void _refresh() {
    final summary = widget.repository.vendor();
    setState(() {
      _summary = summary;
    });
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      WeddingWorkspaceBanner(
        title: widget.vendorName,
        subtitle:
            'Manage your published packages and respond to wedding requests.',
        action: FilledButton(
          onPressed: () => DefaultTabController.of(context).animateTo(1),
          child: const Text('Manage packages'),
        ),
      ),
      const SizedBox(height: 16),
      FutureBuilder<Map<String, dynamic>>(
        future: _summary,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return TextButton(
              onPressed: _refresh,
              child: const Text('Could not load your activity. Try again.'),
            );
          }
          final data = snapshot.requireData;
          final orders = (data['recent'] as List)
              .cast<Map<String, dynamic>>()
              .map(WeddingPackageOrder.fromJson)
              .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (_, size) {
                  final columns = size.maxWidth > 640 ? 4 : 2;
                  final width = (size.maxWidth - 10 * (columns - 1)) / columns;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final (key, label, icon) in [
                        (
                          'published',
                          'Published packages',
                          Icons.inventory_2_outlined,
                        ),
                        ('drafts', 'Draft packages', Icons.edit_note_outlined),
                        (
                          'pending',
                          'Awaiting your reply',
                          Icons.pending_actions_outlined,
                        ),
                        (
                          'confirmed',
                          'Confirmed orders',
                          Icons.event_available_outlined,
                        ),
                      ])
                        SizedBox(
                          width: width,
                          child: WeddingWorkspaceMetric(
                            label: label,
                            value: '${data[key]}',
                            icon: icon,
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Recent orders',
                      style: StudioTheme.heading(
                        StudioTheme.weddingInk,
                        size: 19,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _refresh,
                    tooltip: 'Refresh vendor activity',
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              if (orders.isEmpty) const Text('No incoming orders yet.'),
              for (final order in orders)
                Card(
                  child: ListTile(
                    title: Text(order.packageTitle),
                    subtitle: Text(
                      '${order.clientName} · ${order.isConfirmed ? 'Confirmed' : 'Awaiting confirmation'}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => DefaultTabController.of(context).animateTo(2),
                  ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () =>
                      DefaultTabController.of(context).animateTo(2),
                  child: const Text('Open incoming orders'),
                ),
              ),
            ],
          );
        },
      ),
    ],
  );
}
