import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../core/formatting/shift_stats.dart';
import '../../core/location/location_label.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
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
      await Future.wait([
        appState.loadProfile(),
        appState.refreshMyShifts(),
      ]);
      if (appState.profile == null && mounted) {
        setState(() => _error = 'Could not load profile');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load profile');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleAvailability(AvailabilityStatus next) async {
    final profile = appState.profile;
    if (profile == null) return;
    try {
      await appState.updateProfile(
        fullName: profile.fullName,
        skills: profile.skills,
        preferredCategories: profile.preferredCategories,
        gender: profile.gender,
        availabilityStatus: next,
        workRadiusKm: profile.workRadiusKm,
      );
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = appState.profile;
    final stats = computeWorkerShiftStats(appState.myShifts);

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
                    _JobAlertsBanner(
                      status: appState.push.status,
                      label: appState.push.statusLabel,
                      onEnable: () async {
                        final status = await appState.enableNotifications();
                        if (!context.mounted) return;
                        final message = switch (status) {
                          PushStatus.enabled =>
                            'Notifications enabled for nearby shifts',
                          PushStatus.denied =>
                            'Permission denied — enable Reliever Worker in Android Settings → Apps → Notifications',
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
                    if (profile != null) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () => context.push(AppRoutes.editProfile),
                          icon: const Icon(Icons.my_location),
                          label: Text(
                            profile.latitude == null || profile.longitude == null
                                ? 'Set work location'
                                : 'Update work location',
                          ),
                        ),
                      ),
                    ],
                    if (profile != null) ...[
                      const SizedBox(height: 16),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Available for jobs'),
                        subtitle: Text(profile.availabilityStatus.label),
                        value: profile.availabilityStatus !=
                            AvailabilityStatus.unavailable,
                        activeThumbColor: AppColors.accent,
                        onChanged: (value) => _toggleAvailability(
                          value
                              ? AvailabilityStatus.available
                              : AvailabilityStatus.unavailable,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    const Text(
                      'Work summary',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _WorkSummaryCard(stats: stats),
                    const SizedBox(height: 24),
                    const Text(
                      'Worker',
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
                          label: 'Name',
                          value: profile?.fullName.isNotEmpty == true
                              ? profile!.fullName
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
                          icon: Icons.handyman_outlined,
                          label: 'Skills',
                          value: profile?.skills.isNotEmpty == true
                              ? profile!.skills
                              : '—',
                        ),
                        _InfoRow(
                          icon: Icons.category_outlined,
                          label: 'Categories',
                          value: profile != null &&
                                  profile.preferredCategories.isNotEmpty
                              ? profile.preferredCategories
                                  .map((c) => c.label)
                                  .join(', ')
                              : '—',
                        ),
                        _InfoRow(
                          icon: Icons.wc_outlined,
                          label: 'Gender',
                          value: profile?.gender.label ?? '—',
                        ),
                        _InfoRow(
                          icon: Icons.radar_outlined,
                          label: 'Radius',
                          value: profile != null
                              ? '${profile.workRadiusKm} km'
                              : '—',
                        ),
                        _InfoRow(
                          icon: Icons.place_outlined,
                          label: 'Location',
                          value: profile == null
                              ? '—'
                              : LocationLabel.displayText(
                                  profile.locationLabel,
                                  latitude: profile.latitude,
                                  longitude: profile.longitude,
                                ),
                          emphasizeValue: true,
                        ),
                        _InfoRow(
                          icon: Icons.star_outline,
                          label: 'Rating',
                          value: profile == null
                              ? '—'
                              : profile.ratingAvg > 0
                                  ? profile.ratingAvg.toStringAsFixed(1)
                                  : 'New',
                        ),
                        _InfoRow(
                          icon: Icons.event_available_outlined,
                          label: 'Shifts',
                          value: '${stats.completedCount} completed',
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }
}

class _WorkSummaryCard extends StatelessWidget {
  const _WorkSummaryCard({required this.stats});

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
                child: _WorkStatTile(
                  label: 'Completed',
                  value: '${stats.completedCount}',
                  subtitle: stats.completedCount == 1 ? 'shift' : 'shifts',
                ),
              ),
              Expanded(
                child: _WorkStatTile(
                  label: 'Hours worked',
                  value: stats.hoursLabel,
                ),
              ),
              Expanded(
                child: _WorkStatTile(
                  label: 'Total earned',
                  value: stats.inrLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'From completed shifts · estimated at hourly pay × duration',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}

class _WorkStatTile extends StatelessWidget {
  const _WorkStatTile({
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

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final WorkerProfile? profile;

  @override
  Widget build(BuildContext context) {
    final name = profile?.fullName.isNotEmpty == true
        ? profile!.fullName
        : 'Worker';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'W';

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
                profile?.availabilityStatus.label ?? 'Your profile',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JobAlertsBanner extends StatelessWidget {
  const _JobAlertsBanner({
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
      color: isChrome
          ? const Color(0xFFFFF4E5)
          : Colors.white,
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
                      'Job alerts (FCM)',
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
    this.emphasizeValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool emphasizeValue;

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
            width: 88,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: emphasizeValue ? FontWeight.w600 : FontWeight.w500,
                color: emphasizeValue
                    ? AppColors.textPrimary
                    : AppColors.textPrimary,
                fontSize: emphasizeValue ? 15 : 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
