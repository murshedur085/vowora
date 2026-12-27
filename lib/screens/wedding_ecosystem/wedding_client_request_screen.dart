import 'package:flutter/material.dart';

import '../../core/theme/studio_theme.dart';
import '../../services/wedding_marketplace_repository.dart';
import 'wedding_marketplace_screen.dart';

class WeddingClientRequestScreen extends StatelessWidget {
  const WeddingClientRequestScreen({
    super.key,
    required this.requestId,
    required this.repository,
  });

  final String requestId;
  final WeddingMarketplaceRepository repository;

  @override
  Widget build(BuildContext context) => StudioPageTheme(
    wedding: true,
    child: Scaffold(
      appBar: AppBar(title: const Text('Wedding request')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          WeddingOrdersSection(requestId: requestId, repository: repository),
        ],
      ),
    ),
  );
}
