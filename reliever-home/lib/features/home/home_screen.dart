import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app_state.dart';
import '../../core/formatting/request_duration.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/fade_slide_in.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Timer? _pollTimer;
  int _listTab = 0;

  Future<void> _refresh() async {
    await Future.wait([
      appState.refreshMatchingInsights(),
      appState.refreshRequests(),
      if (appState.profile == null) appState.loadProfile(),
    ]);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appState.addListener(_onChanged);
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _refresh();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    appState.removeListener(_onChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refresh();
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again with OTP.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await appState.signOut();
    if (mounted) context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final profile = appState.profile;
    final insights = appState.matchingInsights;
    final now = DateTime.now();
    final requests = appState.requests;
    final expiredRequests = requests
        .where(
          (r) =>
              r.status == RequestStatus.expired ||
              isOpenRequestExpired(r.status, r.startTime, now),
        )
        .toList();
    final completedRequests =
        requests.where((r) => r.status == RequestStatus.completed).toList();
    final openRequests = requests
        .where(
          (r) =>
              r.status != RequestStatus.completed &&
              !isRequestClosedForOpenList(
                r.status,
                r.startTime,
                r.endTime,
                now,
              ) &&
              !isOpenRequestExpired(r.status, r.startTime, now),
        )
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reliever Home',
              style: GoogleFonts.fraunces(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (profile != null)
              Text(
                profile.displayName,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push(AppRoutes.profile),
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const FadeSlideIn(child: _HeroCard()),
            const SizedBox(height: 20),
            FadeSlideIn(
              delay: const Duration(milliseconds: 60),
              child: _AroundHomeCard(
                insights: insights,
                onTap: () => context.push(AppRoutes.nearbyWorkers),
              ),
            ),
            if (insights?.nearbyInviteActive == true) ...[
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: _RequestCard(
                  insights: insights!,
                  onTap: () => context.push(AppRoutes.nearbyWorkers),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FadeSlideIn(
              delay: const Duration(milliseconds: 100),
              child: _RequestsTabBar(
                selectedIndex: _listTab,
                openCount: openRequests.length,
                completedCount: completedRequests.length,
                expiredCount: expiredRequests.length,
                onChanged: (index) => setState(() => _listTab = index),
              ),
            ),
            const SizedBox(height: 16),
            if (_listTab == 0) ...[
              if (openRequests.isEmpty)
                const FadeSlideIn(
                  delay: Duration(milliseconds: 140),
                  child: _EmptyState(
                    message:
                        'No open requests. Tap Find help nearby to request a worker.',
                  ),
                )
              else
                ...openRequests.map(
                  (request) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RequestListTile(
                      request: request,
                      onTap: () {
                        if (request.homeInvite &&
                            (request.status == RequestStatus.matching ||
                                request.status == RequestStatus.posted)) {
                          context.push(AppRoutes.nearbyWorkers);
                        }
                      },
                      onDelete: request.status == RequestStatus.matching ||
                              request.status == RequestStatus.posted
                          ? () => _confirmDelete(request)
                          : null,
                    ),
                  ),
                ),
            ] else if (_listTab == 1) ...[
              if (completedRequests.isEmpty)
                const FadeSlideIn(
                  delay: Duration(milliseconds: 140),
                  child: _EmptyState(
                    message: 'Completed home help requests appear here.',
                  ),
                )
              else
                ...completedRequests.map(
                  (request) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RequestListTile(
                      request: request,
                      onTap: () {},
                    ),
                  ),
                ),
            ] else ...[
              if (expiredRequests.isEmpty)
                const FadeSlideIn(
                  delay: Duration(milliseconds: 140),
                  child: _EmptyState(
                    message:
                        'Expired requests — unfilled past start time — show up here.',
                  ),
                )
              else
                ...expiredRequests.map(
                  (request) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RequestListTile(
                      request: request,
                      expired: true,
                      onTap: () {},
                      onDelete: () => _confirmDelete(request),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(HomeRequest request) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel request?'),
        content: Text(
          'Cancel the request for “${request.role}”? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.urgent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await appState.deleteRequest(request.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Request cancelled')),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF0E5FA8), AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.32),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Need help at home?',
            style: GoogleFonts.fraunces(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w700,
              height: 1.08,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Request nearby workers for cooking, cleaning, plumbing, solar repair, and more.',
            style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.94),
              height: 1.35,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => context.push(AppRoutes.nearbyWorkers),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryDark,
                minimumSize: const Size(double.infinity, 56),
                textStyle: GoogleFonts.dmSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Find help nearby'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AroundHomeCard extends StatelessWidget {
  const _AroundHomeCard({this.insights, required this.onTap});

  final HomeMatchingInsights? insights;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = insights?.homeWorkersAvailable ?? 0;
    final verified = insights?.verifiedWorkersOnline ?? 0;
    final arrival = insights?.averageArrivalMinutes;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: AppColors.success.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: AppColors.success,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Around your home right now',
                  style: GoogleFonts.fraunces(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (insights == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else ...[
            InkWell(
              onTap: count > 0 ? onTap : null,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        count == 0
                            ? '0 home-help workers online nearby'
                            : '$count workers available for home help'
                                '${verified > 0 ? ' · $verified verified' : ''}',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.35,
                          decoration: count > 0
                              ? TextDecoration.underline
                              : TextDecoration.none,
                          decorationColor: AppColors.success,
                        ),
                      ),
                    ),
                    if (count > 0)
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.success,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _VicinityStatRow(
              text: arrival != null
                  ? 'Average arrival time: $arrival min'
                  : 'Average arrival time: —',
            ),
            const SizedBox(height: 12),
            const _VicinityStatRow(
              text:
                  'Services: plumbing, electrician, sofa & car cleaning, sump cleaning, and more',
            ),
            if (count == 0) ...[
              const SizedBox(height: 14),
              Text(
                'No home-help workers nearby yet. When workers opt into home services near you, they will show up here.',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  height: 1.35,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _VicinityStatRow extends StatelessWidget {
  const _VicinityStatRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.success,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.dmSans(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.insights, required this.onTap});

  final HomeMatchingInsights insights;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pending = insights.nearbyInvitePendingCount;
    final declined = insights.nearbyInviteDeclinedCount;
    final name = insights.nearbyInviteWorkerName;
    final String title;
    final String subtitle;
    if (pending > 0) {
      title = name != null && name.isNotEmpty
          ? 'Waiting on $name'
          : 'Worker request sent';
      subtitle = declined > 0
          ? 'Tap to manage requests · $declined declined'
          : 'Tap to track response on Workers nearby';
    } else {
      title = declined == 1
          ? '1 worker declined'
          : '$declined workers declined';
      subtitle = 'Tap to request another worker nearby';
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.28),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.send_rounded, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.dmSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestsTabBar extends StatelessWidget {
  const _RequestsTabBar({
    required this.selectedIndex,
    required this.openCount,
    required this.completedCount,
    required this.expiredCount,
    required this.onChanged,
  });

  final int selectedIndex;
  final int openCount;
  final int completedCount;
  final int expiredCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ('Open', openCount),
      ('Completed', completedCount),
      ('Expired', expiredCount),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: _RequestsTab(
                label: tabs[i].$1,
                count: tabs[i].$2,
                selected: selectedIndex == i,
                onTap: () => onChanged(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _RequestsTab extends StatelessWidget {
  const _RequestsTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.2)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Text(
        message,
        style: GoogleFonts.dmSans(
          color: AppColors.textSecondary,
          height: 1.4,
        ),
      ),
    );
  }
}

class _RequestListTile extends StatelessWidget {
  const _RequestListTile({
    required this.request,
    required this.onTap,
    this.onDelete,
    this.expired = false,
  });

  final HomeRequest request;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final bool expired;

  @override
  Widget build(BuildContext context) {
    final dayLabel = formatRelativeRequestDay(request.date);
    final timeLabel =
        formatRequestTimeRange12h(request.startTime, request.endTime);
    final service = request.serviceType?.label ?? request.roleTitle;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: expired
                  ? Colors.black.withValues(alpha: 0.06)
                  : AppColors.success.withValues(alpha: 0.2),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service,
                        style: GoogleFonts.dmSans(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$dayLabel · $timeLabel',
                        style: GoogleFonts.dmSans(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₹${request.payInr}/hr · ${request.status.label}',
                        style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
                      ),
                      if (request.invitedWorkerName != null &&
                          request.invitedWorkerName!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Invited: ${request.invitedWorkerName}',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (request.assignedWorkerName != null &&
                          request.assignedWorkerName!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Worker: ${request.assignedWorkerName}',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    tooltip: 'Cancel request',
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, color: AppColors.urgent),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
