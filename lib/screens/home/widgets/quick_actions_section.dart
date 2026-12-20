import 'package:flutter/material.dart';

import '../../../core/theme/studio_theme.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/studio_components.dart';

class QuickActionsSection extends StatelessWidget {
  const QuickActionsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: StudioTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StudioTheme.cardRadius),
        side: const BorderSide(color: StudioTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => Navigator.pushNamed(context, AppRoutes.joinWedding),
        leading: const StudioIcon(
          icon: Icons.qr_code_scanner_rounded,
          color: StudioTheme.accent,
          background: StudioTheme.tint,
        ),
        title: Text(
          'Join an Event',
          style: StudioTheme.heading(StudioTheme.ink, size: 17),
        ),
        subtitle: Text(
          'Use your invite code',
          style: StudioTheme.body(StudioTheme.muted, size: 12),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: StudioTheme.accent,
        ),
      ),
    );
  }
}
