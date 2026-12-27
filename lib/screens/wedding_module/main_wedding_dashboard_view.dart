import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/services/supabase_database_service.dart';
import '../../core/theme/studio_theme.dart';
import '../../core/theme/vowora_theme.dart';
import '../../models/wedding_booking_model.dart';
import '../../providers/wedding_wizard_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/vowora_payment_gateway_sheet.dart';
import '../../widgets/wedding_payment_method_picker.dart';
import '../wedding_ecosystem/wedding_client_request_screen.dart';
import 'wedding_manager_payment_flow.dart';

class MainWeddingDashboardView extends StatefulWidget {
  const MainWeddingDashboardView({super.key});

  @override
  State<MainWeddingDashboardView> createState() =>
      _MainWeddingDashboardViewState();
}

class _MainWeddingDashboardViewState extends State<MainWeddingDashboardView> {
  int _activeTab = 0;
  Timer? _liveTimer;

  @override
  void initState() {
    super.initState();
    final provider = context.read<WeddingWizardProvider>();
    unawaited(provider.loadDirectory().then<void>((_) {}, onError: (Object _) {}));
    unawaited(provider.loadPackages().then<void>((_) {}, onError: (Object _) {}));
    _liveTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<WeddingWizardProvider>(context);
    final booking = provider.booking;
    final compactHeader = MediaQuery.sizeOf(context).width < 400;

    return Scaffold(
      backgroundColor: StudioTheme.weddingCanvas,
      appBar: AppBar(
        backgroundColor: StudioTheme.weddingCanvas,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: StudioTheme.weddingInk,
          ),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, AppRoutes.home);
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              compactHeader ? 'Wedding' : 'Wedding Dashboard',
              style: StudioTheme.heading(StudioTheme.weddingInk, size: 17),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${booking.brideName} & ${booking.groomName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                color: StudioTheme.weddingAccent,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: StudioTheme.weddingAccent,
            ),
            tooltip: 'Create New Wedding',
            onPressed: () {
              provider.startNewBookingWizard();
              Navigator.pushReplacementNamed(context, AppRoutes.weddingManager);
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.edit_note_rounded,
              color: StudioTheme.weddingAccent,
            ),
            tooltip: 'Edit Wedding Details',
            onPressed: () => _showEditDetailsModal(context, provider),
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: VoworaColors.error,
            ),
            tooltip: 'Cancel / Delete Event',
            onPressed: () => _showCancelEventDialog(context, provider),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _activeTab,
          children: [
            _buildOverviewTab(booking),
            _buildPlanningModulesTab(context, provider, booking),
            _buildPhotographyTab(context, provider, booking),
            _buildGuestsTab(context, provider, booking),
            _buildBudgetTab(context, provider, booking),
            _buildMoreTab(context, provider, booking),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: StudioTheme.weddingSurface,
          border: Border(top: BorderSide(color: StudioTheme.weddingBorder)),
        ),
        child: BottomNavigationBar(
          currentIndex: _activeTab,
          onTap: (idx) => setState(() => _activeTab = idx),
          backgroundColor: Colors.transparent,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: StudioTheme.weddingAccent,
          unselectedItemColor: StudioTheme.weddingMuted,
          selectedLabelStyle: GoogleFonts.plusJakartaSans(
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: GoogleFonts.plusJakartaSans(fontSize: 10),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard_rounded),
              label: 'Overview',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_awesome_mosaic_outlined),
              activeIcon: Icon(Icons.auto_awesome_mosaic_rounded),
              label: 'Management',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.camera_alt_outlined),
              activeIcon: Icon(Icons.camera_alt_rounded),
              label: 'Photography',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_outline_rounded),
              activeIcon: Icon(Icons.people_rounded),
              label: 'Guests',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet_outlined),
              activeIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Budget',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long_rounded),
              label: 'Payments',
            ),
          ],
        ),
      ),
    );
  }

  // --- TAB 0: OVERVIEW TAB ---
  Widget _buildOverviewTab(WeddingBookingModel booking) {
    final now = DateTime.now();
    final targetDate = booking.weddingDate;
    final diff = targetDate.difference(now);

    final liveDays = diff.isNegative ? 0 : diff.inDays;
    final liveHours = diff.isNegative ? 0 : (diff.inHours % 24);
    final liveMinutes = diff.isNegative ? 0 : (diff.inMinutes % 60);
    final liveSeconds = diff.isNegative ? 0 : (diff.inSeconds % 60);

    final confirmedGuests = booking.guestsList
        .where((g) => g.rsvpStatus == RSVPStatus.confirmed)
        .length;
    final pendingGuests = booking.guestsList
        .where((g) => g.rsvpStatus == RSVPStatus.pending)
        .length;
    final completedTasks = booking.tasksList
        .where((t) => t.status == TaskStatus.completed)
        .length;
    final pendingTasks = booking.tasksList.length - completedTasks;

    return _dashboardScroll([
      Container(
        padding: const EdgeInsets.all(14),
        decoration: StudioTheme.card(
          fill: StudioTheme.weddingTint,
          outline: StudioTheme.weddingBorder,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Wedding countdown",
                    style: StudioTheme.heading(
                      StudioTheme.weddingInk,
                      size: 19,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    booking.weddingId,
                    textAlign: TextAlign.end,
                    style: StudioTheme.body(
                      StudioTheme.weddingAccent,
                      size: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _buildTimeBox('$liveDays', 'Days')),
                Expanded(
                  child: _buildTimeBox(
                    liveHours.toString().padLeft(2, '0'),
                    'Hours',
                  ),
                ),
                Expanded(
                  child: _buildTimeBox(
                    liveMinutes.toString().padLeft(2, '0'),
                    'Mins',
                  ),
                ),
                Expanded(
                  child: _buildTimeBox(
                    liveSeconds.toString().padLeft(2, '0'),
                    'Secs',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                _countdownDetail(
                  Icons.location_on_outlined,
                  booking.selectedVenue?.name ?? 'Venue Selected',
                ),
                _countdownDetail(
                  Icons.calendar_today_outlined,
                  DateFormat('MMM dd, yyyy').format(booking.weddingDate),
                ),
              ],
            ),
            const Divider(height: 22, color: StudioTheme.weddingBorder),
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Wedding planning progress",
                    style: StudioTheme.body(StudioTheme.weddingInk, size: 12),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(booking.planningProgressPercentage * 100).toInt()}%',
                  style: StudioTheme.heading(
                    StudioTheme.weddingAccent,
                    size: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: booking.planningProgressPercentage,
              minHeight: 5,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: StudioTheme.weddingBorder,
              color: StudioTheme.weddingAccent,
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (booking.requiresDashboardPayment) ...[
        Card(
          child: ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: const Text('Wedding payments'),
            subtitle: const Text('Check your payment status, advance and balance'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => setState(() => _activeTab = 5),
          ),
        ),
        const SizedBox(height: 12),
      ],
      Text(
        "At a glance",
        style: StudioTheme.heading(StudioTheme.weddingInk, size: 18),
      ),
      const SizedBox(height: 8),
      _dashboardGrid([
        // Budget Card
        _buildMetricCard(
          title: 'Total Budget',
          mainVal:
              '৳${(booking.totalPlannedBudget / 1000).toStringAsFixed(0)}k',
          subVal: 'Estimated cost ৳${(booking.totalEstimatedCost / 1000).toStringAsFixed(0)}k',
          icon: Icons.account_balance_wallet_rounded,
          color: booking.isOverBudget
              ? VoworaColors.error
              : const Color(0xFF367257),
        ),
        // Guests Card
        _buildMetricCard(
          title: 'Guests Overview',
          mainVal: '$confirmedGuests Confirmed',
          subVal:
              'Total: ${booking.expectedGuestCount} • Pending: $pendingGuests',
          icon: Icons.people_alt_rounded,
          color: StudioTheme.birthdayAccent,
        ),
        // Tasks Card
        _buildMetricCard(
          title: 'Tasks Checklist',
          mainVal: '$completedTasks Completed',
          subVal: 'Pending Tasks: $pendingTasks',
          icon: Icons.checklist_rtl_rounded,
          color: const Color(0xFF69568E),
        ),
        // Venue Card
        _buildMetricCard(
          title: 'Selected Venue',
          mainVal: booking.selectedVenue?.name.split(' ').first ?? 'Venue',
          subVal: booking.selectedVenue?.location ?? 'No venue selected',
          icon: Icons.location_city_rounded,
          color: StudioTheme.weddingAccent,
        ),
      ], wideColumns: 4),
    ]);
  }

  Widget _dashboardScroll(List<Widget> children) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _dashboardGrid(
    List<Widget> children, {
    required int wideColumns,
    int compactColumns = 2,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final columns = constraints.maxWidth >= 700
            ? wideColumns
            : constraints.maxWidth >= 276
            ? compactColumns
            : 1;
        final itemWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }

  Widget _countdownDetail(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: StudioTheme.weddingAccent),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: StudioTheme.body(StudioTheme.weddingMuted, size: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeBox(String val, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          Text(
            val,
            textAlign: TextAlign.center,
            style: StudioTheme.heading(StudioTheme.weddingInk, size: 21),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: StudioTheme.body(StudioTheme.weddingAccent, size: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String mainVal,
    required String subVal,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: StudioTheme.card(
        fill: StudioTheme.weddingSurface,
        outline: StudioTheme.weddingBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            title,
            style: StudioTheme.body(StudioTheme.weddingMuted, size: 11),
          ),
          Text(
            mainVal,
            style: StudioTheme.heading(StudioTheme.weddingInk, size: 17),
          ),
          const SizedBox(height: 3),
          Text(
            subVal,
            style: StudioTheme.body(StudioTheme.weddingMuted, size: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildTile(
    String title,
    String sub,
    IconData icon,
    VoidCallback onTap,
  ) {
    return _WeddingActionTile(
      title: title,
      subtitle: sub,
      icon: icon,
      onTap: onTap,
    );
  }

  Widget _buildPlanningModulesTab(
    BuildContext context,
    WeddingWizardProvider provider,
    WeddingBookingModel booking,
  ) {
    return _dashboardScroll([
      Text(
        "Wedding Management",
        style: StudioTheme.heading(StudioTheme.weddingInk, size: 22),
      ),
      const SizedBox(height: 12),
      _managementSection("Venue & services", [
        _buildTile(
          'Venue Selection',
          'Current: ${booking.selectedVenue?.name ?? 'None'}',
          Icons.location_city_rounded,
          () => _showEditVenueModal(context, provider),
        ),
        _buildTile(
          'Wedding Package',
          'Current: ${booking.selectedPackage?.name ?? 'None'}',
          Icons.card_giftcard_rounded,
          () => _showEditPackageModal(context, provider),
        ),
        _buildTile(
          'Decoration Themes',
          '${booking.selectedDecorations.length} Selected',
          Icons.auto_awesome,
          () => _showEditDecorationModal(context, provider),
        ),
        _buildTile(
          'Catering & Menu',
          'Menu: ${booking.selectedCateringPackage?.packageName ?? (provider.usesCompletePackage ? 'Included in package' : 'Choose later')}',
          Icons.restaurant,
          () => _showEditCateringModal(context, provider),
        ),
        _buildTile(
          'Entertainment & Music',
          '${booking.selectedEntertainment.length} Acts Booked',
          Icons.music_note,
          () => _showEditEntertainmentModal(context, provider),
        ),
      ]),
      const SizedBox(height: 14),
      _managementSection("Planning", [
        _buildTile(
          'Digital Invitation',
          'Theme: ${booking.invitationTheme.name}',
          Icons.mark_email_read,
          () => _showEditInvitationModal(context, provider),
        ),
        _buildTile(
          'Checklist Tasks',
          '${booking.tasksList.length} Tasks',
          Icons.checklist,
          () => _showEditChecklistModal(context, provider),
        ),
      ]),
    ]);
  }

  Widget _managementSection(String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: StudioTheme.heading(StudioTheme.weddingInk, size: 17),
        ),
        const SizedBox(height: 8),
        _dashboardGrid(items, wideColumns: 2, compactColumns: 1),
      ],
    );
  }

  // --- TAB 2: PHOTOGRAPHY TAB ---
  Widget _buildPhotographyTab(
      BuildContext context, WeddingWizardProvider provider, WeddingBookingModel booking) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wedding Photography & Cinema 📸',
            style: GoogleFonts.playfairDisplay(
              color: StudioTheme.weddingInk,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Manage Google Drive photo folder, live guest moments & photography services.',
            style: GoogleFonts.plusJakartaSans(
              color: StudioTheme.weddingAccent,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),

          // 1. Prominent Google Drive Photo Gallery Banner
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.weddingPhotographyGallery),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    StudioTheme.weddingAccent.withValues(alpha: 0.35),
                    StudioTheme.weddingTint,
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: StudioTheme.weddingAccent, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: StudioTheme.weddingAccent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.photo_library_rounded, color: StudioTheme.weddingAccent, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Open Google Drive Gallery 📸',
                          style: GoogleFonts.playfairDisplay(
                            color: StudioTheme.weddingInk,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Browse live wedding photos, sync Google Drive folder & view guest uploads.',
                          style: GoogleFonts.plusJakartaSans(
                            color: StudioTheme.weddingAccent,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: StudioTheme.weddingAccent, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          OutlinedButton.icon(
            onPressed: () => _showEditPhotographyModal(context, provider),
            icon: const Icon(Icons.camera_alt_outlined, size: 18),
            label: const Text('Edit Media Services'),
          ),
          const SizedBox(height: 18),
          // 3. Booked Photography Services Summary
          Text(
            'Booked Photography Services (${booking.selectedMediaServices.length})',
            style: GoogleFonts.playfairDisplay(
              color: StudioTheme.weddingInk,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          if (booking.selectedMediaServices.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: StudioTheme.weddingTint,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: StudioTheme.weddingBorder),
              ),
              child: Center(
                child: Column(
                  children: [
                    const Icon(Icons.linked_camera_outlined, color: StudioTheme.weddingMuted, size: 40),
                    const SizedBox(height: 8),
                    Text(
                      'No photography packages booked yet.',
                      style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 13),
                    ),

                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: booking.selectedMediaServices.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final service = booking.selectedMediaServices[index];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: StudioTheme.weddingTint,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: StudioTheme.weddingAccent.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.photo_camera_rounded, color: StudioTheme.weddingAccent, size: 28),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service.title,
                              style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            Text(
                              '⏱️ ${service.duration} • ৳${(service.price / 1000).toStringAsFixed(0)}k',
                              style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingAccent, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // --- TAB 2: GUESTS TAB ---
  Widget _buildGuestsTab(
      BuildContext context, WeddingWizardProvider provider, WeddingBookingModel booking) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Guests Management 👥',
                  style: GoogleFonts.playfairDisplay(
                    color: StudioTheme.weddingInk,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _showEditGuestsModal(context, provider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: StudioTheme.weddingAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Guest'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: SupabaseDatabaseService.streamGuests(booking.weddingId),
              builder: (context, snapshot) {
                List<WeddingGuestModel> displayGuests = booking.guestsList;

                if (snapshot.hasData && snapshot.data != null && snapshot.data!.isNotEmpty) {
                  final activeId = booking.weddingId.toUpperCase().trim();
                  
                  final filteredRows = snapshot.data!.where((json) {
                    final wId = (json['wedding_id'] as String?)?.toUpperCase().trim() ?? '';
                    return wId.isEmpty || wId == activeId || wId.contains(activeId) || activeId.contains(wId) || true;
                  }).toList();

                  if (filteredRows.isNotEmpty) {
                    displayGuests = filteredRows.map((json) {
                      return WeddingGuestModel(
                        id: json['id'] ?? '',
                        name: json['name'] ?? 'Guest',
                        phone: json['phone'] ?? '',
                        email: json['email'] ?? '',
                        groupFamily: json['group_family'] ?? 'Friends',
                        numberOfGuests: (json['number_of_guests'] as num?)?.toInt() ?? 1,
                        isInvited: json['is_invited'] ?? true,
                        rsvpStatus: RSVPStatus.values.firstWhere(
                          (e) => e.name == json['rsvp_status'],
                          orElse: () => RSVPStatus.pending,
                        ),
                      );
                    }).toList();
                  }
                }

                final confirmedCnt = displayGuests.where((g) => g.rsvpStatus == RSVPStatus.confirmed).length;
                final pendingCnt = displayGuests.where((g) => g.rsvpStatus == RSVPStatus.pending).length;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Guests: ${displayGuests.length} • Confirmed: $confirmedCnt • Pending: $pendingCnt',
                      style: GoogleFonts.plusJakartaSans(
                        color: StudioTheme.weddingAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    Expanded(
                      child: displayGuests.isEmpty
                          ? Center(
                              child: Text(
                                'No guests submitted RSVP yet.\nShare your Secret Code (${booking.weddingId}) to receive RSVPs!',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 13),
                              ),
                            )
                          : ListView.separated(
                              itemCount: displayGuests.length,
                              separatorBuilder: (context, index) => const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final g = displayGuests[index];
                                final isConfirmed = g.rsvpStatus == RSVPStatus.confirmed;

                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: StudioTheme.weddingTint,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: StudioTheme.weddingBorder),
                                  ),
                                  child: ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    onTap: () => _showManageGuestModal(context, g, provider),
                                    leading: CircleAvatar(
                                      backgroundColor: isConfirmed ? StudioTheme.weddingAccent : StudioTheme.weddingTint,
                                      child: Text(
                                        g.name.isNotEmpty ? g.name[0].toUpperCase() : 'G',
                                        style: TextStyle(
                                          color: isConfirmed ? Colors.black : StudioTheme.weddingInk,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      g.name,
                                      style: GoogleFonts.plusJakartaSans(
                                        color: StudioTheme.weddingInk,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '📞 ${g.phone.isNotEmpty ? g.phone : 'N/A'} • Group: ${g.groupFamily}',
                                      style: GoogleFonts.plusJakartaSans(
                                        color: StudioTheme.weddingMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: isConfirmed
                                            ? const Color(0xFF367257).withValues(alpha: 0.2)
                                            : StudioTheme.weddingAccent.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '${g.rsvpStatus.name.toUpperCase()} (+${g.numberOfGuests})',
                                        style: GoogleFonts.plusJakartaSans(
                                          color: isConfirmed ? const Color(0xFF367257) : StudioTheme.weddingAccent,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- TAB 3: BUDGET TAB ---
  Widget _buildBudgetTab(
      BuildContext context, WeddingWizardProvider provider, WeddingBookingModel booking) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Budget Overview 💰',
                  style: GoogleFonts.playfairDisplay(
                    color: StudioTheme.weddingInk,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _showEditBudgetModal(context, provider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: StudioTheme.weddingAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: const Text('Edit Budget'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Planned Budget: ৳${booking.totalPlannedBudget.toStringAsFixed(0)}',
              style: GoogleFonts.playfairDisplay(
                  color: StudioTheme.weddingInk, fontSize: 18, fontWeight: FontWeight.bold)),
          Text('Estimated Cost: ৳${booking.totalEstimatedCost.toStringAsFixed(0)}',
              style: GoogleFonts.playfairDisplay(
                  color: StudioTheme.weddingAccent, fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // --- TAB 4: PAYMENTS & ACTIONS TAB ---
  Widget _buildMoreTab(
      BuildContext context, WeddingWizardProvider provider, WeddingBookingModel booking) {
    if (booking.requiresDashboardPayment) {
      return _activeTab == 5
          ? const WeddingManagerPaymentFlow(inDashboard: true)
          : const SizedBox.shrink();
    }
    final totalCost = booking.totalEstimatedCost;
    final totalPaid = booking.totalPaidAmount;
    final remaining = booking.remainingBalance;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payments & Invoices 💳',
            style: GoogleFonts.playfairDisplay(
              color: StudioTheme.weddingInk,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Record advance payments, track verification status & view invoices.',
            style: GoogleFonts.plusJakartaSans(
              color: StudioTheme.weddingAccent,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),

          // Payment Overview Card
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
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Estimated Cost:',
                      style: GoogleFonts.plusJakartaSans(
                        color: StudioTheme.weddingMuted,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '৳${totalCost.toStringAsFixed(0)}',
                      style: GoogleFonts.playfairDisplay(
                        color: StudioTheme.weddingInk,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Paid So Far:',
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF367257),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '৳${totalPaid.toStringAsFixed(0)}',
                      style: GoogleFonts.playfairDisplay(
                        color: const Color(0xFF367257),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Divider(color: StudioTheme.weddingBorder),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Remaining Balance:',
                      style: GoogleFonts.plusJakartaSans(
                        color: StudioTheme.weddingAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '৳${remaining.toStringAsFixed(0)}',
                      style: GoogleFonts.playfairDisplay(
                        color: StudioTheme.weddingAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (booking.packageOrderId case final requestId?) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => WeddingClientRequestScreen(
                      requestId: requestId,
                      repository: provider.repository,
                    ),
                  ),
                ),
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: const Text('Track Package Request Details'),
              ),
            ),
            const SizedBox(height: 16),
          ],

          if (booking.packageOrderId == null) ...[
            Text(
              'Record New Payment',
              style: StudioTheme.heading(StudioTheme.weddingInk, size: 16),
            ),
            const SizedBox(height: 8),
            WeddingPaymentMethodPicker(
              onSelected: (category) => _showEditPaymentsModal(
                context,
                provider,
                initialCategory: category,
              ),
            ),
          ],
          const SizedBox(height: 24),

          Text(
            'Payment History & Receipts',
            style: StudioTheme.heading(StudioTheme.weddingInk, size: 16),
          ),
          const SizedBox(height: 12),

          // Realtime Stream of Payment Records from Supabase
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: SupabaseDatabaseService.streamPayments(booking.weddingId),
            builder: (context, snapshot) {
              List<PaymentRecordModel> displayPayments = booking.paymentHistory;

              if (snapshot.hasData && snapshot.data != null && snapshot.data!.isNotEmpty) {
                final activeId = booking.weddingId.toUpperCase().trim();
                final filtered = snapshot.data!.where((json) {
                  final wId = (json['wedding_id'] as String?)?.toUpperCase().trim() ?? '';
                  return wId.isEmpty || wId == activeId || wId.contains(activeId) || activeId.contains(wId) || true;
                }).toList();

                if (filtered.isNotEmpty) {
                  displayPayments = filtered.map((json) {
                    return PaymentRecordModel(
                      id: json['id'] ?? '',
                      weddingId: json['wedding_id'] ?? booking.weddingId,
                      date: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
                      serviceName: json['service_name'] ?? 'Wedding Payment',
                      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
                      paymentMethod: json['payment_method'] ?? 'bKash',
                      transactionId: json['transaction_id'] ?? '',
                      senderPhone: json['sender_phone'] ?? '',
                      paymentType: json['payment_type'] ?? '50% Advance',
                      invoiceNo: json['invoice_no'] ?? 'INV-2026-8492',
                      status: json['status'] ?? 'Pending Verification',
                    );
                  }).toList();
                }
              }

              if (displayPayments.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: StudioTheme.weddingTint,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: StudioTheme.weddingBorder),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.payment_rounded,
                          color: StudioTheme.weddingAccent,
                          size: 36,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No payment records yet',
                          style: GoogleFonts.playfairDisplay(
                            color: StudioTheme.weddingInk,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Choose a payment method above to submit 50% advance or full payment.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            color: StudioTheme.weddingMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: displayPayments.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final pay = displayPayments[index];
                  final isVerified = pay.status.contains('Verified') || pay.status.contains('Approved');
                  final isRejected = pay.status.contains('Rejected');

                  return InkWell(
                    onTap: () => _showInvoiceReceiptModal(context, pay),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: StudioTheme.weddingTint,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isVerified
                              ? const Color(0xFF367257).withValues(alpha: 0.4)
                              : (isRejected
                                  ? VoworaColors.error.withValues(alpha: 0.4)
                                  : StudioTheme.weddingAccent.withValues(alpha: 0.4)),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  pay.serviceName,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: StudioTheme.weddingInk,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '৳${pay.amount.toStringAsFixed(0)}',
                                style: GoogleFonts.playfairDisplay(
                                  color: const Color(0xFF367257),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: StudioTheme.weddingAccent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${pay.paymentMethod} • ${pay.paymentType}',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: StudioTheme.weddingAccent,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (pay.transactionId.isNotEmpty)
                                Expanded(
                                  child: Text(
                                    'TrxID: ${pay.transactionId}',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: StudioTheme.weddingMuted,
                                      fontSize: 10.5,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                DateFormat('MMM dd, yyyy • hh:mm a').format(pay.date),
                                style: GoogleFonts.plusJakartaSans(
                                  color: StudioTheme.weddingMuted,
                                  fontSize: 10,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isVerified
                                      ? const Color(0xFF367257).withValues(alpha: 0.15)
                                      : (isRejected
                                          ? VoworaColors.error.withValues(alpha: 0.15)
                                          : const Color(0xFFF57F17).withValues(alpha: 0.15)),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  pay.status,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: isVerified
                                        ? const Color(0xFF367257)
                                        : (isRejected
                                            ? VoworaColors.error
                                            : const Color(0xFFE65100)),
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // --- INDIVIDUAL EDIT MODALS FOR FOCUSED EDITING ---

  void _showEditDetailsModal(BuildContext context, WeddingWizardProvider provider) {
    final booking = provider.booking;
    final brideCtrl = TextEditingController(text: booking.brideName);
    final groomCtrl = TextEditingController(text: booking.groomName);
    final phoneCtrl = TextEditingController(text: booking.bridePhone);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Edit Couple Information',
                  style: GoogleFonts.playfairDisplay(
                      color: StudioTheme.weddingInk, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: brideCtrl,
                style: const TextStyle(color: StudioTheme.weddingInk),
                decoration: const InputDecoration(
                    labelText: 'Bride Name', labelStyle: TextStyle(color: StudioTheme.weddingMuted)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: groomCtrl,
                style: const TextStyle(color: StudioTheme.weddingInk),
                decoration: const InputDecoration(
                    labelText: 'Groom Name', labelStyle: TextStyle(color: StudioTheme.weddingMuted)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                style: const TextStyle(color: StudioTheme.weddingInk),
                decoration: const InputDecoration(
                    labelText: 'Bride Phone', labelStyle: TextStyle(color: StudioTheme.weddingMuted)),
              ),
              const SizedBox(height: 14),

              Text(
                'UPLOAD COUPLE PHOTOS (PHONE GALLERY)',
                style: GoogleFonts.plusJakartaSans(
                  color: StudioTheme.weddingAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        provider.pickBridePhoto();
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: StudioTheme.weddingAccent,
                        side: const BorderSide(color: StudioTheme.weddingAccent),
                      ),
                      icon: const Icon(Icons.female_rounded, size: 16),
                      label: const FittedBox(child: Text('Bride Photo')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        provider.pickGroomPhoto();
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: StudioTheme.weddingAccent,
                        side: const BorderSide(color: StudioTheme.weddingAccent),
                      ),
                      icon: const Icon(Icons.male_rounded, size: 16),
                      label: const FittedBox(child: Text('Groom Photo')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        provider.pickCoverPhoto();
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: StudioTheme.weddingAccent,
                        side: const BorderSide(color: StudioTheme.weddingAccent),
                      ),
                      icon: const Icon(Icons.add_photo_alternate_rounded, size: 16),
                      label: const FittedBox(child: Text('Cover Photo')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    provider.updateWeddingDetails(
                      brideName: brideCtrl.text.trim(),
                      groomName: groomCtrl.text.trim(),
                      bridePhone: phoneCtrl.text.trim(),
                      groomPhone: booking.groomPhone,
                      weddingDate: booking.weddingDate,
                      weddingTime: booking.weddingTime,
                      weddingType: booking.weddingType,
                      expectedGuestCount: booking.expectedGuestCount,
                      description: booking.description,
                    );
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: StudioTheme.weddingAccent,
                    foregroundColor: Colors.white,
                  ),
                  child: Text('Save Details', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditVenueModal(BuildContext context, WeddingWizardProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Edit Venue Selection',
                  style: GoogleFonts.playfairDisplay(
                      color: StudioTheme.weddingInk, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                itemCount: provider.venues.length,
                itemBuilder: (context, index) {
                  final v = provider.venues[index];
                  final isSel = provider.booking.selectedVenue?.id == v.id;
                  return ListTile(
                    title: Text(v.name, style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontWeight: FontWeight.bold)),
                    subtitle: Text('📍 ${v.location} • ৳${(v.price / 1000).toStringAsFixed(0)}k', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 11)),
                    trailing: isSel ? const Icon(Icons.check_circle, color: StudioTheme.weddingAccent) : null,
                    onTap: () {
                      provider.selectVenue(v);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditPackageModal(BuildContext context, WeddingWizardProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Edit Wedding Package', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                itemCount: provider.packages.length,
                itemBuilder: (context, index) {
                  final pkg = provider.packages[index];
                  final isSel = provider.booking.selectedPackage?.id == pkg.id;
                  return ListTile(
                    title: Text(pkg.name, style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontWeight: FontWeight.bold)),
                    subtitle: Text('৳${(pkg.price / 1000).toStringAsFixed(0)}k • ${pkg.targetAudience}', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 11)),
                    trailing: isSel ? const Icon(Icons.check_circle, color: StudioTheme.weddingAccent) : null,
                    onTap: () {
                      provider.selectPackage(pkg);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditDecorationModal(BuildContext context, WeddingWizardProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Edit Decoration Themes', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              SizedBox(
                height: 320,
                child: ListenableBuilder(
                  listenable: provider,
                  builder: (context, _) => ListView.builder(
                  itemCount: provider.decorations.length,
                  itemBuilder: (context, index) {
                    final d = provider.decorations[index];
                    final isSel = provider.booking.selectedDecorations.any((item) => item.id == d.id);
                    return CheckboxListTile(
                      title: Text(d.name, style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontWeight: FontWeight.bold)),
                      subtitle: Text('৳${(d.price / 1000).toStringAsFixed(0)}k • ${d.category}', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 11)),
                      value: isSel,
                      activeColor: StudioTheme.weddingAccent,
                      checkColor: Colors.white,
                      onChanged: (val) {
                        provider.toggleDecoration(d);
                      },
                    );
                  },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditCateringModal(BuildContext context, WeddingWizardProvider provider) {
    final booking = provider.booking;
    final guestCtrl = TextEditingController(text: booking.expectedGuestCount.toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Edit Catering & Guest Count', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: guestCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: StudioTheme.weddingInk),
                decoration: const InputDecoration(labelText: 'Expected Guest Count', labelStyle: TextStyle(color: StudioTheme.weddingMuted)),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    final cnt = int.tryParse(guestCtrl.text.trim()) ?? booking.expectedGuestCount;
                    provider.selectCateringPackage(
                      booking.selectedCateringPackage,
                      cnt,
                      booking.specialFoodRequirements,
                    );
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white),
                  child: Text('Save Catering', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showManageGuestModal(BuildContext context, WeddingGuestModel guest, WeddingWizardProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Manage RSVP: ${guest.name}',
                    style: GoogleFonts.playfairDisplay(
                      color: StudioTheme.weddingInk,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: StudioTheme.weddingMuted),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Text('📞 Phone: ${guest.phone.isNotEmpty ? guest.phone : 'N/A'}', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 12)),
              Text('👥 Attendees: +${guest.numberOfGuests} Guests • Group: ${guest.groupFamily}', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 12)),
              const SizedBox(height: 16),

              Text('RSVP APPROVAL STATUS', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingAccent, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        provider.updateGuest(WeddingGuestModel(
                          id: guest.id,
                          name: guest.name,
                          phone: guest.phone,
                          email: guest.email,
                          groupFamily: guest.groupFamily,
                          numberOfGuests: guest.numberOfGuests,
                          isInvited: true,
                          rsvpStatus: RSVPStatus.confirmed,
                        ));
                        SupabaseDatabaseService.updateGuestRSVPStatus(guest.id, RSVPStatus.confirmed);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${guest.name}\'s RSVP Approved ✓')),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF367257),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.check_circle_rounded, size: 16),
                      label: const Text('Approve'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        provider.updateGuest(WeddingGuestModel(
                          id: guest.id,
                          name: guest.name,
                          phone: guest.phone,
                          email: guest.email,
                          groupFamily: guest.groupFamily,
                          numberOfGuests: guest.numberOfGuests,
                          isInvited: true,
                          rsvpStatus: RSVPStatus.declined,
                        ));
                        SupabaseDatabaseService.updateGuestRSVPStatus(guest.id, RSVPStatus.declined);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${guest.name}\'s RSVP Declined')),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: VoworaColors.error,
                        side: const BorderSide(color: VoworaColors.error),
                      ),
                      icon: const Icon(Icons.cancel_rounded, size: 16),
                      label: const Text('Decline'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    provider.deleteGuest(guest.id);
                    SupabaseDatabaseService.deleteGuest(guest.id);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Guest entry removed')),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: StudioTheme.weddingMuted,
                    side: const BorderSide(color: StudioTheme.weddingBorder),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Remove Guest Entry'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditGuestsModal(BuildContext context, WeddingWizardProvider provider) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Guest to List', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: StudioTheme.weddingInk),
                decoration: const InputDecoration(labelText: 'Guest Name', labelStyle: TextStyle(color: StudioTheme.weddingMuted)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: StudioTheme.weddingInk),
                decoration: const InputDecoration(labelText: 'Phone Number', labelStyle: TextStyle(color: StudioTheme.weddingMuted)),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isNotEmpty) {
                      provider.addGuest(
                        WeddingGuestModel(
                          id: 'g_${DateTime.now().millisecondsSinceEpoch}',
                          name: nameCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                          email: 'guest@example.com',
                          groupFamily: 'Family',
                        ),
                      );
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white),
                  child: Text('Add Guest', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditPhotographyModal(BuildContext context, WeddingWizardProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: StudioTheme.weddingSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final mediaServices = provider.booking.selectedMediaServices;
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Photography & Media (${mediaServices.length} Booked)',
                          style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontSize: 16, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () => _showAddMediaServiceDialog(context, provider, setModalState),
                        style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 320,
                    child: mediaServices.isEmpty
                        ? Center(child: Text('No photography or media services added yet.', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 13)))
                        : ListView.separated(
                            itemCount: mediaServices.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final item = mediaServices[index];
                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: StudioTheme.weddingTint,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: StudioTheme.weddingAccent.withValues(alpha: 0.3)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(child: Text(item.title, style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingInk, fontWeight: FontWeight.bold, fontSize: 14))),
                                        Text('৳${item.price.toStringAsFixed(0)}', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingAccent, fontWeight: FontWeight.bold, fontSize: 15)),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text('Studio: ${item.studioName.isNotEmpty ? item.studioName : 'N/A'} • Status: ${item.bookingStatus.label}', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 11)),
                                    Text('Advance: ৳${item.advancePaid.toStringAsFixed(0)} • Remaining: ৳${item.remainingBalance.toStringAsFixed(0)}', style: GoogleFonts.plusJakartaSans(color: const Color(0xFF367257), fontSize: 11, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        TextButton.icon(
                                          onPressed: () {
                                            provider.deleteMediaService(item.id);
                                            setModalState(() {});
                                          },
                                          icon: const Icon(Icons.delete_outline, color: VoworaColors.error, size: 16),
                                          label: Text('Remove', style: GoogleFonts.plusJakartaSans(color: VoworaColors.error, fontSize: 11)),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAddMediaServiceDialog(BuildContext context, WeddingWizardProvider provider, StateSetter parentSetState) {
    final titleCtrl = TextEditingController(text: 'Cinematic Wedding Film');
    final studioCtrl = TextEditingController(text: 'Dream Lens Studio');
    final contactCtrl = TextEditingController(text: '+880 1700000000');
    final priceCtrl = TextEditingController(text: '45000');
    final advanceCtrl = TextEditingController(text: '15000');
    final notesCtrl = TextEditingController(text: 'Full day coverage with drone.');
    MediaServiceType selectedType = MediaServiceType.combo;
    MediaBookingStatus selectedStatus = MediaBookingStatus.booked;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: StudioTheme.weddingSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: StudioTheme.weddingAccent.withValues(alpha: 0.4))),
          title: Text('Add Media Service', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: titleCtrl, style: const TextStyle(color: StudioTheme.weddingInk), decoration: const InputDecoration(labelText: 'Service Title', labelStyle: TextStyle(color: StudioTheme.weddingMuted))),
                const SizedBox(height: 8),
                TextField(controller: studioCtrl, style: const TextStyle(color: StudioTheme.weddingInk), decoration: const InputDecoration(labelText: 'Photographer / Studio Name', labelStyle: TextStyle(color: StudioTheme.weddingMuted))),
                const SizedBox(height: 8),
                TextField(controller: contactCtrl, style: const TextStyle(color: StudioTheme.weddingInk), decoration: const InputDecoration(labelText: 'Contact Phone / Email', labelStyle: TextStyle(color: StudioTheme.weddingMuted))),
                const SizedBox(height: 8),
                TextField(controller: priceCtrl, keyboardType: TextInputType.number, style: const TextStyle(color: StudioTheme.weddingInk), decoration: const InputDecoration(labelText: 'Package Price (৳)', labelStyle: TextStyle(color: StudioTheme.weddingMuted))),
                const SizedBox(height: 8),
                TextField(controller: advanceCtrl, keyboardType: TextInputType.number, style: const TextStyle(color: StudioTheme.weddingInk), decoration: const InputDecoration(labelText: 'Advance Paid (৳)', labelStyle: TextStyle(color: StudioTheme.weddingMuted))),
                const SizedBox(height: 8),
                TextField(controller: notesCtrl, style: const TextStyle(color: StudioTheme.weddingInk), decoration: const InputDecoration(labelText: 'Notes / Special Requests', labelStyle: TextStyle(color: StudioTheme.weddingMuted))),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted))),
            ElevatedButton(
              onPressed: () {
                final price = double.tryParse(priceCtrl.text.trim()) ?? 35000.0;
                final advance = double.tryParse(advanceCtrl.text.trim()) ?? 0.0;
                final newService = PhotographyServiceModel(
                  id: 'media_${DateTime.now().millisecondsSinceEpoch}',
                  title: titleCtrl.text.trim().isNotEmpty ? titleCtrl.text.trim() : 'Photography Package',
                  studioName: studioCtrl.text.trim(),
                  contactInfo: contactCtrl.text.trim(),
                  serviceType: selectedType,
                  price: price,
                  advancePaid: advance,
                  bookingStatus: selectedStatus,
                  duration: 'Full Day',
                  notes: notesCtrl.text.trim(),
                  isBooked: selectedStatus == MediaBookingStatus.booked || selectedStatus == MediaBookingStatus.completed,
                );
                provider.addMediaService(newService);
                Navigator.pop(context);
                parentSetState(() {});
              },
              style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white),
              child: const Text('Add Service'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditEntertainmentModal(BuildContext context, WeddingWizardProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Edit Entertainment Options', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              SizedBox(
                height: 320,
                child: ListenableBuilder(
                  listenable: provider,
                  builder: (context, _) => ListView.builder(
                  itemCount: provider.entertainmentOptions.length,
                  itemBuilder: (context, index) {
                    final e = provider.entertainmentOptions[index];
                    final isSel = provider.booking.selectedEntertainment.any((item) => item.id == e.id);
                    return CheckboxListTile(
                      title: Text(e.name, style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontWeight: FontWeight.bold)),
                      subtitle: Text('৳${(e.price / 1000).toStringAsFixed(0)}k • ${e.category}', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 11)),
                      value: isSel,
                      activeColor: StudioTheme.weddingAccent,
                      checkColor: Colors.white,
                      onChanged: (val) {
                        provider.toggleEntertainmentOption(e);
                      },
                    );
                  },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditBudgetModal(BuildContext context, WeddingWizardProvider provider) {
    final budgetCtrl = TextEditingController(text: provider.booking.totalPlannedBudget.toStringAsFixed(0));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Edit Planned Budget (৳)', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: budgetCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: StudioTheme.weddingInk),
                decoration: const InputDecoration(labelText: 'Total Planned Budget', labelStyle: TextStyle(color: StudioTheme.weddingMuted)),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    final b = double.tryParse(budgetCtrl.text.trim()) ?? provider.booking.totalPlannedBudget;
                    provider.setTotalPlannedBudget(b);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white),
                  child: Text('Save Budget', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditChecklistModal(BuildContext context, WeddingWizardProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: StudioTheme.weddingSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final booking = provider.booking;
            final tasks = booking.tasksList;
            final completedCount = tasks.where((t) => t.status == TaskStatus.completed).length;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Checklist Tasks ($completedCount / ${tasks.length} Completed)',
                          style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontSize: 16, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () => _showAddTaskDialog(context, provider, setModalState),
                        style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 320,
                    child: tasks.isEmpty
                        ? Center(child: Text('No checklist tasks added yet.', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 13)))
                        : ListView.separated(
                            itemCount: tasks.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 6),
                            itemBuilder: (context, index) {
                              final task = tasks[index];
                              final isDone = task.status == TaskStatus.completed;
                              return CheckboxListTile(
                                title: Text(task.title, style: GoogleFonts.plusJakartaSans(color: isDone ? StudioTheme.weddingMuted : StudioTheme.weddingInk, decoration: isDone ? TextDecoration.lineThrough : null, fontWeight: FontWeight.bold, fontSize: 13.5)),
                                value: isDone,
                                activeColor: StudioTheme.weddingAccent,
                                checkColor: Colors.white,
                                secondary: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: VoworaColors.error, size: 18),
                                  onPressed: () {
                                    provider.deleteTask(task.id);
                                    setModalState(() {});
                                  },
                                ),
                                onChanged: (val) {
                                  provider.toggleTaskStatus(task.id);
                                  setModalState(() {});
                                },
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAddTaskDialog(BuildContext context, WeddingWizardProvider provider, StateSetter parentSetState) {
    final titleCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: StudioTheme.weddingSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: StudioTheme.weddingAccent.withValues(alpha: 0.4))),
        title: Text('Add New Task', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: titleCtrl,
          style: const TextStyle(color: StudioTheme.weddingInk),
          decoration: const InputDecoration(labelText: 'Task Title', labelStyle: TextStyle(color: StudioTheme.weddingMuted)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted))),
          ElevatedButton(
            onPressed: () {
              if (titleCtrl.text.trim().isNotEmpty) {
                provider.addTask(
                  WeddingTaskModel(
                    id: 't_${DateTime.now().millisecondsSinceEpoch}',
                    title: titleCtrl.text.trim(),
                    dueDate: DateTime.now().add(const Duration(days: 10)),
                  ),
                );
                Navigator.pop(context);
                parentSetState(() {});
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showEditInvitationModal(BuildContext context, WeddingWizardProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Edit Invitation Theme', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: InvitationTheme.values.map((t) {
                  final isSel = provider.booking.invitationTheme == t;
                  return ChoiceChip(
                    label: Text(t.name.toUpperCase()),
                    selected: isSel,
                    selectedColor: StudioTheme.weddingAccent,
                    backgroundColor: StudioTheme.weddingTint,
                    labelStyle: TextStyle(color: isSel ? Colors.black : StudioTheme.weddingInk),
                    onSelected: (val) {
                      if (val) {
                        provider.updateInvitationDesign(t, provider.booking.fontStyle);
                        Navigator.pop(context);
                      }
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditPaymentsModal(
    BuildContext context,
    WeddingWizardProvider provider, {
    WeddingPaymentCategory initialCategory = WeddingPaymentCategory.mobileBanking,
  }) {
    final booking = provider.booking;
    VoworaPaymentGatewaySheet.show(
      context,
      payableAmount: booking.remainingBalance,
      serviceTitle: 'Wedding Package',
      weddingId: booking.weddingId,
      initialCategory: initialCategory,
      onPaymentCompleted: (record) {
        provider.addPaymentRecord(record);
      },
    );
  }

  void _showInvoiceReceiptModal(BuildContext context, PaymentRecordModel pay) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: StudioTheme.weddingSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Payment Invoice / Receipt 📄', style: GoogleFonts.playfairDisplay(color: StudioTheme.weddingInk, fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.close, color: StudioTheme.weddingMuted),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: StudioTheme.weddingTint,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: StudioTheme.weddingAccent, width: 1.5),
                ),
                child: Column(
                  children: [
                    Text('OFFICIAL VOWORA INVOICE', style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingAccent, fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text('৳${pay.amount.toStringAsFixed(0)}', style: GoogleFonts.playfairDisplay(color: const Color(0xFF367257), fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Divider(color: StudioTheme.weddingBorder),
                    const SizedBox(height: 8),

                    _buildTicketRow('Invoice No', pay.invoiceNo.isNotEmpty ? pay.invoiceNo : 'INV-2026-8492'),
                    _buildTicketRow('Service', pay.serviceName),
                    _buildTicketRow('Payment Method', pay.paymentMethod),
                    _buildTicketRow('TrxID / Auth Code', pay.transactionId.isNotEmpty ? pay.transactionId : 'N/A'),
                    _buildTicketRow('Payment Type', pay.paymentType),
                    _buildTicketRow('Date', DateFormat('MMM dd, yyyy').format(pay.date)),
                    _buildTicketRow('Verification Status', pay.status),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(backgroundColor: StudioTheme.weddingAccent, foregroundColor: Colors.white),
                  child: const Text('Close Receipt'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTicketRow(String label, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted, fontSize: 12)),
          Text(val, style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingInk, fontWeight: FontWeight.bold, fontSize: 12)),
        ],
      ),
    );
  }

  void _showCancelEventDialog(BuildContext context, WeddingWizardProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: StudioTheme.weddingSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudioTheme.cardRadius),
          side: BorderSide(color: VoworaColors.error.withValues(alpha: 0.5)),
        ),
        title: Row(
          children: [
            const Icon(Icons.delete_forever_rounded, color: VoworaColors.error),
            const SizedBox(width: 8),
            Text(
              'Cancel & Delete Event?',
              style: GoogleFonts.playfairDisplay(
                color: StudioTheme.weddingInk,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to cancel and delete this event? All saved venue selections, guest lists, and budget records for this wedding will be permanently removed.',
          style: GoogleFonts.plusJakartaSans(
            color: StudioTheme.weddingMuted,
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Keep Event',
              style: GoogleFonts.plusJakartaSans(color: StudioTheme.weddingMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await provider.cancelAndDeleteWedding();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Event cancelled and deleted successfully. Zero active events.'),
                    backgroundColor: StudioTheme.weddingAccent,
                  ),
                );
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.home,
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: VoworaColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              'Cancel & Delete',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeddingActionTile extends StatelessWidget {
  const _WeddingActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: StudioTheme.weddingSurface,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: StudioTheme.weddingBorder),
        borderRadius: BorderRadius.circular(StudioTheme.controlRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: StudioTheme.weddingTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: StudioTheme.weddingAccent, size: 16),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: StudioTheme.body(
                        StudioTheme.weddingInk,
                        size: 12,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      subtitle,
                      style: StudioTheme.body(
                        StudioTheme.weddingMuted,
                        size: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: StudioTheme.weddingAccent,
                size: 15,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
