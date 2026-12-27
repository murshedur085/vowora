import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/studio_theme.dart';
import '../../models/wedding_marketplace.dart';
import '../../models/wedding_package_template.dart';

class WeddingPackageRecommendations extends StatelessWidget {
  const WeddingPackageRecommendations({
    super.key,
    required this.savedTemplates,
    required this.onSelect,
  });

  final Map<String, WeddingVendorPackage> savedTemplates;
  final ValueChanged<WeddingPackageTemplate>? onSelect;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(StudioTheme.heroRadius),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/wedding_hero.jpg',
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF23392D), Color(0xD9365B47)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recommended packages',
                    style: StudioTheme.heading(Colors.white, size: 24),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Choose a starting package, then set the venue and price.',
                    style: StudioTheme.body(Colors.white, size: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            for (final template in WeddingPackageTemplate.values)
              SizedBox(
                width: constraints.maxWidth >= 760
                    ? (constraints.maxWidth - 24) / 3
                    : constraints.maxWidth,
                child: _TemplateCard(
                  template: template,
                  saved: savedTemplates[template.name],
                  onSelect: onSelect == null ? null : () => onSelect!(template),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.saved,
    required this.onSelect,
  });

  final WeddingPackageTemplate template;
  final WeddingVendorPackage? saved;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final (icon, tint, tier) = switch (template) {
      WeddingPackageTemplate.essentials => (
        Icons.eco_outlined,
        StudioTheme.weddingTint,
        WeddingPackageBudgetTier.low,
      ),
      WeddingPackageTemplate.signature => (
        Icons.local_florist_outlined,
        const Color(0xFFF1E6EB),
        WeddingPackageBudgetTier.medium,
      ),
      WeddingPackageTemplate.grand => (
        Icons.auto_awesome_outlined,
        const Color(0xFFF4E9D6),
        WeddingPackageBudgetTier.high,
      ),
    };
    return DecoratedBox(
      decoration: StudioTheme.card(
        fill: StudioTheme.weddingSurface,
        outline: StudioTheme.weddingBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: tint,
                  foregroundColor: StudioTheme.weddingInk,
                  child: Icon(icon, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tier.label} budget',
                        style: StudioTheme.body(
                          StudioTheme.weddingAccent,
                          size: 12,
                        ),
                      ),
                      Text(
                        template.title,
                        style: StudioTheme.heading(
                          StudioTheme.weddingInk,
                          size: 17,
                        ),
                      ),
                      Text(
                        template.guestSummary,
                        style: StudioTheme.body(
                          StudioTheme.weddingMuted,
                          size: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Suggested price ${NumberFormat.currency(locale: 'en', symbol: '৳', decimalDigits: 0).format(template.suggestedPrice)}',
                style: StudioTheme.body(StudioTheme.weddingAccent, size: 13),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: saved == null
                  ? TextButton(
                      onPressed: onSelect,
                      child: Text('Use ${template.title}'),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        saved!.published ? 'Published' : 'Draft saved',
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
