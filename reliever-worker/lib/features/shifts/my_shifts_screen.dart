import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../app_state.dart';
import '../../core/formatting/shift_duration.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import '../auth/logout.dart';

class MyShiftsScreen extends StatefulWidget {
  const MyShiftsScreen({super.key});

  @override
  State<MyShiftsScreen> createState() => _MyShiftsScreenState();
}

class _MyShiftsScreenState extends State<MyShiftsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    appState.addListener(_onStateChanged);
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) appState.refreshMyShifts();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _tabs.dispose();
    appState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  List<MyShift> _filter(String relation) {
    final now = DateTime.now();
    final shifts = appState.myShifts;
    return switch (relation) {
      'INTERESTED' => shifts
          .where(
            (s) =>
                s.workerRelation.toUpperCase() == 'INTERESTED' &&
                !isOpenShiftExpired(s.status, s.startTime, now),
          )
          .toList(),
      'ASSIGNED' => shifts
          .where(
            (s) =>
                s.workerRelation.toUpperCase() == 'ASSIGNED' &&
                s.status != ShiftStatus.completed &&
                s.status != ShiftStatus.cancelled,
          )
          .toList(),
      'PAST' => shifts
          .where(
            (s) =>
                s.status == ShiftStatus.completed ||
                s.status == ShiftStatus.cancelled ||
                s.workerRelation.toUpperCase() == 'COMPLETED' ||
                (s.workerRelation.toUpperCase() == 'INTERESTED' &&
                    isOpenShiftExpired(s.status, s.startTime, now)),
          )
          .toList(),
      _ => shifts,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          'My Shifts',
          style: GoogleFonts.fraunces(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push(AppRoutes.profile),
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: () => confirmAndLogout(context),
            icon: const Icon(Icons.logout),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.accent,
          tabs: const [
            Tab(text: 'Interested'),
            Tab(text: 'Assigned'),
            Tab(text: 'Past'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _ShiftList(shifts: _filter('INTERESTED')),
          _ShiftList(shifts: _filter('ASSIGNED')),
          _ShiftList(shifts: _filter('PAST')),
        ],
      ),
    );
  }
}

class _ShiftList extends StatelessWidget {
  const _ShiftList({required this.shifts});

  final List<MyShift> shifts;

  @override
  Widget build(BuildContext context) {
    if (shifts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Nothing here yet',
            style: GoogleFonts.dmSans(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final dateFmt = DateFormat('EEE d MMM');
    final timeFmt = DateFormat('HH:mm');
    final now = DateTime.now();

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: () => appState.refreshMyShifts(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: shifts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final shift = shifts[index];
          final expired = isOpenShiftExpired(shift.status, shift.startTime, now);
          return Material(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.push(
                AppRoutes.jobDetail.replaceFirst(':id', shift.id),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            shift.roleTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        if (shift.urgent && !expired) const UrgentBadge(),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${shift.shopName} · ${shift.shopType.label}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${dateFmt.format(shift.shiftDate)} · '
                      '${timeFmt.format(shift.startTime)}–${timeFmt.format(shift.endTime)} · '
                      '${formatShiftDuration(shift.endTime.difference(shift.startTime))}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          '₹${shift.payInr}/hr',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        ShiftStatusChip(
                          status: shift.status,
                          expired: expired,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
