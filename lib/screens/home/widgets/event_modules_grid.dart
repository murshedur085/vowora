import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/studio_theme.dart';
import '../../../providers/wedding_wizard_provider.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/vowora_cached_image.dart';
import '../../../widgets/studio_components.dart';

class EventModulesGrid extends StatelessWidget {
  final BoxConstraints constraints;

  const EventModulesGrid({super.key, required this.constraints});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Event Categories',
          style: StudioTheme.heading(StudioTheme.ink, size: 23),
        ),
        const SizedBox(height: 14),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: constraints.maxWidth > 600 ? 3 : 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            mainAxisExtent: 180,
          ),
          children: [
            // 1. Wedding
            _EventCategoryCard(
              title: 'Wedding',
              subtitle: 'Bespoke ceremony',
              icon: Icons.favorite_rounded,
              accentColor: StudioTheme.weddingAccent,
              route: AppRoutes.weddingManager,
              bgImageUrl: 'assets/images/wedding_hero.jpg',
              onCustomTap: () {
                final provider = Provider.of<WeddingWizardProvider>(
                  context,
                  listen: false,
                );
                if (provider.booking.isConfirmed) {
                  Navigator.pushNamed(context, AppRoutes.weddingDashboard);
                } else {
                  Navigator.pushNamed(context, AppRoutes.weddingManager);
                }
              },
            ),
            // 2. Birthday
            _EventCategoryCard(
              title: 'Birthday',
              subtitle: 'Milestone parties',
              icon: Icons.cake_rounded,
              accentColor: StudioTheme.birthdayAccent,
              route: AppRoutes.birthdayStudio,
              bgImageUrl: 'assets/images/birthday/birthday_hero.jpg',
            ),
            // 3. Anniversary
            _EventCategoryCard(
              title: 'Anniversary',
              subtitle: 'Celebrating love',
              icon: Icons.celebration_rounded,
              accentColor: StudioTheme.accent,
              route: AppRoutes.anniversary,
              bgImageUrl:
                  'https://images.unsplash.com/photo-1511795409834-ef04bbd61622',
            ),
            // 4. Gatherings
            _EventCategoryCard(
              title: 'Gatherings',
              subtitle: 'Private galas',
              icon: Icons.groups_rounded,
              accentColor: Color(0xFF326F69),
              route: AppRoutes.gatherings,
              bgImageUrl:
                  'https://images.unsplash.com/photo-1492684223066-81342ee5ff30',
            ),
            // 5. Conference
            _EventCategoryCard(
              title: 'Conference',
              subtitle: 'Corporate summits',
              icon: Icons.business_center_rounded,
              accentColor: StudioTheme.conferenceAccent,
              route: AppRoutes.cLandingPage,
              bgImageUrl: 'assets/conference/c_wall.png',
            ),
            // 6. Custom Event
            _EventCategoryCard(
              title: 'Custom Event',
              subtitle: 'Tailored luxury',
              icon: Icons.dashboard_customize_rounded,
              accentColor: Color(0xFF5C547D),
              route: AppRoutes.customEvent,
              bgImageUrl:
                  'https://images.unsplash.com/photo-1464366400600-7168b8af9bc3',
            ),
          ],
        ),
      ],
    );
  }
}

class _EventCategoryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final String route;
  final String bgImageUrl;
  final VoidCallback? onCustomTap;

  const _EventCategoryCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.route,
    required this.bgImageUrl,
    this.onCustomTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(StudioTheme.cardRadius);
    return DecoratedBox(
      decoration: StudioTheme.card(
        outline: accentColor.withValues(alpha: 0.30),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onCustomTap ?? () => Navigator.pushNamed(context, route),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: VoworaCachedImage(
                          imageUrl: bgImageUrl,
                          contextSize: ImageContextSize.card,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        left: 7,
                        top: 7,
                        child: StudioIcon(
                          icon: icon,
                          color: accentColor,
                          background: StudioTheme.surface,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(5, 8, 5, 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: StudioTheme.heading(
                                StudioTheme.ink,
                                size: 16,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: StudioTheme.body(
                                StudioTheme.muted,
                                size: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_outward_rounded,
                        size: 17,
                        color: accentColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
