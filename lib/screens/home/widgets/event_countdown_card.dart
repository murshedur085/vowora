import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/studio_theme.dart';
import '../../../core/theme/vowora_theme.dart';
import '../../../models/wedding_profile.dart';
import '../../../providers/wedding_wizard_provider.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/studio_components.dart';

class EventCountdownCard extends StatefulWidget {
  final WeddingProfile? activeEvent;

  const EventCountdownCard({super.key, this.activeEvent});

  @override
  State<EventCountdownCard> createState() => _EventCountdownCardState();
}

class _EventCountdownCardState extends State<EventCountdownCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wizardProvider = Provider.of<WeddingWizardProvider>(context);
    final booking = wizardProvider.booking;

    final bool hasUserCreatedWedding = booking.brideName.trim().isNotEmpty && booking.isConfirmed;

    if (!hasUserCreatedWedding) {
      return StudioHero(
        image: 'assets/images/wedding_hero.jpg',
        shade: const Color(0xFF492E27),
        title: 'Plan your next celebration',
        subtitle: 'Find a studio for your wedding, birthday or conference.',
        action: ElevatedButton.icon(
          onPressed: () {
            wizardProvider.startNewBookingWizard();
            Navigator.pushNamed(context, AppRoutes.weddingManager);
          },
          style: StudioTheme.primary(StudioTheme.accent),
          icon: const Icon(Icons.favorite_outline_rounded, size: 18),
          label: const Text('Start Wedding Planning'),
        ),
      );
    }

    // ===== LUXURY ACTIVE EVENT COUNTDOWN HERO CARD =====
    final days = booking.daysUntilWedding;
    final formattedDate = DateFormat('EEEE, MMMM dd, yyyy').format(booking.weddingDate);

    return ClipRRect(
      borderRadius: BorderRadius.circular(StudioTheme.heroRadius),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/wedding_hero.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.35),
                    Colors.black.withValues(alpha: 0.70),
                    Colors.black.withValues(alpha: 0.92),
                  ],
                ),
              ),
            ),
          ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(StudioTheme.heroRadius),
                border: Border.all(
                  color: VoworaColors.champagneGold.withValues(alpha: 0.4),
                  width: 1.2,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.black.withValues(alpha: 0.55),
                    Colors.black.withValues(alpha: 0.35),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${booking.brideName} & ${booking.groomName}',
                          style: GoogleFonts.playfairDisplay(
                            color: VoworaColors.textPrimary,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: VoworaColors.champagneGold.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: VoworaColors.champagneGold.withValues(alpha: 0.45)),
                        ),
                        child: Text(
                          booking.weddingId,
                          style: GoogleFonts.plusJakartaSans(
                            color: VoworaColors.champagneGold,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        days > 0 ? '$days' : '0',
                        style: GoogleFonts.playfairDisplay(
                          color: VoworaColors.textPrimary,
                          fontSize: 58,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Flexible(
                        child: Text(
                          days == 1 ? 'Day Until The\nGrand Celebration' : 'Days Until The\nGrand Celebration',
                          style: GoogleFonts.playfairDisplay(
                            color: VoworaColors.champagneGold,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            fontStyle: FontStyle.italic,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Divider(color: Colors.white.withValues(alpha: 0.15)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_month_outlined, size: 15, color: VoworaColors.champagneGold),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                formattedDate,
                                style: GoogleFonts.plusJakartaSans(
                                  color: VoworaColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 15, color: VoworaColors.champagneGold),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                booking.selectedVenue?.name ?? 'Venue Selected',
                                style: GoogleFonts.plusJakartaSans(
                                  color: VoworaColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.weddingDashboard),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: VoworaColors.champagneGold,
                        side: const BorderSide(color: VoworaColors.champagneGold, width: 1.2),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      icon: const Icon(Icons.visibility_rounded, size: 16),
                      label: Text(
                        'View Event Details',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
