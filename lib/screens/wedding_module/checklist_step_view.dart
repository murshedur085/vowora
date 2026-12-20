import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/studio_theme.dart';
import '../../models/wedding_booking_model.dart';
import '../../providers/wedding_wizard_provider.dart';

class ChecklistStepView extends StatelessWidget {
  const ChecklistStepView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<WeddingWizardProvider>(context);
    final tasks = provider.booking.tasksList;
    final progress = provider.booking.planningProgressPercentage;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Step 9: Planning Checklist 📋',
            style: GoogleFonts.playfairDisplay(
              color: StudioTheme.weddingInk,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Track all pre-wedding milestones & deadlines.',
            style: GoogleFonts.plusJakartaSans(
              color: StudioTheme.weddingAccent,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),

          // Overall Progress Bar Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: StudioTheme.weddingTint,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: StudioTheme.weddingAccent.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Wedding Planning Progress',
                      style: GoogleFonts.plusJakartaSans(
                        color: StudioTheme.weddingInk,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${(progress * 100).toInt()}%',
                      style: GoogleFonts.playfairDisplay(
                        color: StudioTheme.weddingAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: StudioTheme.weddingTint,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      StudioTheme.weddingAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Task Items List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: tasks.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final task = tasks[index];
              final isDone = task.status == TaskStatus.completed;

              return Material(
                color: isDone
                    ? StudioTheme.weddingTint
                    : StudioTheme.weddingSurface,
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: StudioTheme.weddingBorder),
                  borderRadius: BorderRadius.circular(
                    StudioTheme.controlRadius,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
                  value: isDone,
                  activeColor: StudioTheme.weddingAccent,
                  checkColor: Colors.white,
                  side: const BorderSide(color: StudioTheme.weddingMuted),
                  onChanged: (_) => provider.toggleTaskStatus(task.id),
                  title: Text(
                    task.title,
                    style: StudioTheme.body(StudioTheme.weddingInk, size: 13)
                        .copyWith(
                          fontWeight: FontWeight.w700,
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                  ),
                  subtitle: Text(
                    'Due: ${DateFormat('MMM dd, yyyy').format(task.dueDate)} • Priority: ${task.priority.name.toUpperCase()}',
                    style: StudioTheme.body(StudioTheme.weddingMuted, size: 11),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                provider.setStep(10); // Continue to Budget
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: StudioTheme.weddingAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(StudioTheme.cardRadius),
                ),
              ),
              child: Text(
                'Continue to Budget',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
