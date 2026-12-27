import 'package:flutter/material.dart';

import '../../core/theme/studio_theme.dart';

class WeddingWorkspaceBanner extends StatelessWidget {
  const WeddingWorkspaceBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ClipRRect(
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
              colors: [Color(0xFF193126), Color(0xDF28483A)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: StudioTheme.heading(Colors.white, size: 27)),
              const SizedBox(height: 6),
              Text(subtitle, style: StudioTheme.body(Colors.white)),
              if (action case final button?) ...[
                const SizedBox(height: 12),
                button,
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class WeddingWorkspaceMetric extends StatelessWidget {
  const WeddingWorkspaceMetric({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: StudioTheme.card(
      fill: StudioTheme.weddingSurface,
      outline: StudioTheme.weddingBorder,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: StudioTheme.weddingAccent),
        const SizedBox(height: 8),
        Text(
          value,
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 21),
        ),
        Text(
          label,
          style: StudioTheme.body(StudioTheme.weddingMuted, size: 12),
        ),
      ],
    ),
  );
}
