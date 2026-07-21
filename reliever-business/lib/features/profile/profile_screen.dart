import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../core/formatting/shift_stats.dart';
import '../../core/push/push_notification_service.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    appState.addListener(_onStateChanged);
    appState.push.addListener(_onStateChanged);
    unawaited(appState.push.refreshStatus());
    if (appState.profile == null) {
      _load();
    }
  }

  @override
  void dispose() {
    appState.removeListener(_onStateChanged);
    appState.push.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Future.wait([appState.loadProfile(), appState.refreshShifts()]);
      if (appState.profile == null && mounted) {
        setState(() => _error = 'Could not load profile');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load profile');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = appState.profile;
    final stats = computeBusinessShiftStats(appState.shifts);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.home),
        ),
        actions: [
          if (profile != null)
            TextButton(
              onPressed: () => context.push(AppRoutes.editProfile),
              child: const Text('Edit'),
            ),
        ],
      ),
      body: _loading && profile == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && profile == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _ProfileHeader(profile: profile),
                    const SizedBox(height: 16),
                    _CandidateAlertsBanner(
                      status: appState.push.status,
                      label: appState.push.statusLabel,
                      onEnable: () async {
                        final status = await appState.enableNotifications();
                        if (!context.mounted) return;
                        final message = switch (status) {
                          PushStatus.enabled =>
                            'Notifications enabled for new candidates',
                          PushStatus.denied =>
                            'Permission denied — enable Reliever Business in Android Settings → Apps → Notifications',
                          PushStatus.unavailable =>
                            'Add google-services.json from Firebase, then rebuild the Android app',
                          PushStatus.unsupported =>
                            'This is Chrome — FCM needs an Android emulator or phone. Device toolbar is not enough.',
                          PushStatus.needsPermission =>
                            'Permission was not granted',
                        };
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(message)),
                        );
                        setState(() {});
                      },
                    ),
                    const SizedBox(height: 16),
                    if (profile != null)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => context.push(AppRoutes.editProfile),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit profile'),
                        ),
                      ),
                    const SizedBox(height: 24),
                    const Text(
                      'Shift activity',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ShiftActivityCard(stats: stats),
                    const SizedBox(height: 24),
                    const Text(
                      'Business',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _InfoCard(
                      children: [
                        _InfoRow(
                          icon: Icons.person_outline,
                          label: 'Owner',
                          value: profile?.ownerName.isNotEmpty == true
                              ? profile!.ownerName
                              : '—',
                        ),
                        _InfoRow(
                          icon: Icons.phone_outlined,
                          label: 'Phone',
                          value: profile?.phone.isNotEmpty == true
                              ? profile!.phone
                              : (appState.phone ?? '—'),
                        ),
                        _InfoRow(
                          icon: Icons.store_outlined,
                          label: 'Shop',
                          value: profile?.shop.name ?? '—',
                        ),
                        _InfoRow(
                          icon: Icons.category_outlined,
                          label: 'Type',
                          value: profile?.shop.type.label ?? '—',
                        ),
                        _InfoRow(
                          icon: Icons.location_on_outlined,
                          label: 'Address',
                          value: profile != null
                              ? '${profile.shop.address}, ${profile.shop.locality}'
                              : '—',
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }
}

class _ShiftActivityCard extends StatelessWidget {
  const _ShiftActivityCard({required this.stats});

  final ShiftWorkStats stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Completed',
                  value: '${stats.completedCount}',
                  subtitle: stats.completedCount == 1 ? 'shift' : 'shifts',
                ),
              ),
              Expanded(
                child: _StatTile(
                  label: 'Hours assigned',
                  value: stats.hoursLabel,
                ),
              ),
              Expanded(
                child: _StatTile(
                  label: 'Total payments',
                  value: stats.inrLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'From completed shifts · hourly pay × duration',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    this.subtitle,
  });

  final String label;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}

class _CandidateAlertsBanner extends StatelessWidget {
  const _CandidateAlertsBanner({
    required this.status,
    required this.label,
    required this.onEnable,
  });

  final PushStatus status;
  final String label;
  final Future<void> Function() onEnable;

  @override
  Widget build(BuildContext context) {
    final isChrome = status == PushStatus.unsupported;
    return Material(
      color: isChrome ? const Color(0xFFFFF4E5) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onEnable,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isChrome
                  ? const Color(0xFFE6A23C)
                  : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                status == PushStatus.enabled
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Candidate alerts (FCM)',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    if (isChrome) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Chrome device mode ≠ Android emulator. Run:\n'
                        'flutter run -d android',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (status == PushStatus.needsPermission ||
                  status == PushStatus.denied ||
                  status == PushStatus.unavailable)
                TextButton(
                  onPressed: onEnable,
                  child: const Text('Enable'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final BusinessProfile? profile;

  @override
  Widget build(BuildContext context) {
    final name = profile?.ownerName.isNotEmpty == true
        ? profile!.ownerName
        : 'Business owner';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'B';

    return Row(
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                profile?.shop.name ?? 'Your shop',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: AppColors.primary),
          const SizedBox(width: 12),
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
