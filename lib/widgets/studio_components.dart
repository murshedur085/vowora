import 'package:flutter/material.dart';

import '../core/theme/studio_theme.dart';

class StudioHeading extends StatelessWidget {
  const StudioHeading({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.tint,
    this.ink = StudioTheme.ink,
    this.muted = StudioTheme.muted,
    this.action,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color tint;
  final Color ink;
  final Color muted;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StudioIcon(icon: icon, color: accent, background: tint),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: StudioTheme.heading(ink)),
              const SizedBox(height: 4),
              Text(subtitle, style: StudioTheme.body(muted)),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

class StudioIcon extends StatelessWidget {
  const StudioIcon({
    super.key,
    required this.icon,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class StudioHero extends StatelessWidget {
  const StudioHero({
    super.key,
    required this.image,
    required this.shade,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final String image;
  final Color shade;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(StudioTheme.heroRadius);
    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        alignment: Alignment.bottomLeft,
        children: [
          Positioned.fill(
            child: Image.asset(
              image,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => ColoredBox(color: shade),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [shade.withValues(alpha: 0.10), shade],
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 224,
              minWidth: double.infinity,
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 36),
                  Text(
                    title,
                    style: StudioTheme.heading(Colors.white, size: 25),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: StudioTheme.body(Colors.white, size: 13),
                  ),
                  if (action != null) ...[const SizedBox(height: 14), action!],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
