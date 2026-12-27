import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/theme/studio_theme.dart';
import '../models/wedding_vendor_listing.dart';

class WeddingVendorPhoto extends StatelessWidget {
  const WeddingVendorPhoto({super.key, required this.listing});

  final WeddingVendorListing listing;

  @override
  Widget build(BuildContext context) {
    final source = listing.photo;
    if (source == null || source.scheme != 'https' || source.host.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final target =
                constraints.maxWidth * MediaQuery.devicePixelRatioOf(context);
            final decodeWidth = target <= 480
                ? 480
                : target <= 800
                ? 800
                : 1200;
            return Image.network(
              source.toString(),
              width: double.infinity,
              height: 146,
              cacheWidth: kIsWeb ? null : decodeWidth,
              fit: BoxFit.cover,
              semanticLabel: '${listing.name} portfolio photo',
              webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
              frameBuilder: (_, child, frame, synchronouslyLoaded) =>
                  frame != null || synchronouslyLoaded
                  ? child
                  : const _PhotoPlaceholder(),
              errorBuilder: (_, error, stack) =>
                  const _PhotoPlaceholder(unavailable: true),
            );
          },
        ),
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({this.unavailable = false});

  final bool unavailable;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: StudioTheme.weddingTint,
    child: SizedBox(
      width: double.infinity,
      height: 146,
      child: Center(
        child: unavailable
            ? const Text('Photo unavailable')
            : const Icon(
                Icons.image_outlined,
                color: StudioTheme.weddingAccent,
              ),
      ),
    ),
  );
}
