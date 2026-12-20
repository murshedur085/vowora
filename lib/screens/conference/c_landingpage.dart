import 'package:flutter/material.dart';

import '../../core/theme/studio_theme.dart';
import '../../routes/app_routes.dart';
import '../../widgets/studio_components.dart';

class ConferenceLandingPage extends StatelessWidget {
  const ConferenceLandingPage({super.key});

  static const _services = [
    (
      title: 'Halls',
      description: 'Find event spaces sized for your conference.',
      icon: Icons.roofing_rounded,
    ),
    (
      title: 'Restaurant & Food',
      description: 'Plan menus and catering for every guest.',
      icon: Icons.restaurant_rounded,
    ),
    (
      title: 'Sound & Screens',
      description: 'Equip the room for clear, confident presentations.',
      icon: Icons.volume_up_rounded,
    ),
    (
      title: 'Decorations',
      description: 'Create a polished setting for your event.',
      icon: Icons.local_florist_rounded,
    ),
    (
      title: 'Photography',
      description: 'Capture the moments and the message.',
      icon: Icons.camera_alt_rounded,
    ),
    (
      title: 'Transportation',
      description: 'Coordinate guest and team travel.',
      icon: Icons.directions_car_filled_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: StudioTheme.conferenceCanvas,
      appBar: AppBar(
        backgroundColor: StudioTheme.conferenceCanvas,
        foregroundColor: StudioTheme.ink,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Conference Studio',
          style: StudioTheme.heading(StudioTheme.ink, size: 22),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            StudioTheme.gutter,
            12,
            StudioTheme.gutter,
            32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StudioHeading(
                title: 'Conference Studio',
                subtitle: 'Find venues and services for your conference.',
                icon: Icons.business_center_outlined,
                accent: StudioTheme.conferenceAccent,
                tint: StudioTheme.conferenceTint,
              ),
              const SizedBox(height: 24),
              StudioHero(
                image: 'assets/conference/c_wall.png',
                shade: const Color(0xFF402B23),
                title: 'Bring every detail into one plan',
                subtitle: 'Coordinate your team, guests and providers.',
                action: ElevatedButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.conferenceCreate),
                  style: StudioTheme.primary(StudioTheme.conferenceAccent),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Create Now'),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'What We Provide',
                style: StudioTheme.heading(StudioTheme.ink, size: 22),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 720 ? 3 : 2;
                  const gap = 12.0;
                  final cardWidth =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final service in _services)
                        SizedBox(
                          width: cardWidth,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 174),
                            padding: const EdgeInsets.all(14),
                            decoration: StudioTheme.card(
                              outline: StudioTheme.conferenceBorder,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                StudioIcon(
                                  icon: service.icon,
                                  color: StudioTheme.conferenceAccent,
                                  background: StudioTheme.conferenceTint,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  service.title,
                                  style: StudioTheme.heading(
                                    StudioTheme.ink,
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  service.description,
                                  style: StudioTheme.body(
                                    StudioTheme.muted,
                                    size: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
