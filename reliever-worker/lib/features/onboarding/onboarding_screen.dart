import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../core/location/device_location.dart';
import '../../core/location/location_label.dart';
import '../../core/location/location_resolver.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/places_repository.dart';
import '../../models/models.dart';
import '../../widgets/place_search_field.dart';
import '../../widgets/skills_checklist.dart';

/// Profile wizard: name + capabilities → gender → availability + radius.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  final _nameController = TextEditingController();
  final _locationSearchController = TextEditingController();
  final Set<WorkerSkill> _skills = {};
  final Set<HomeServiceType> _homeServices = {};
  WorkerGender _gender = WorkerGender.unspecified;
  AvailabilityStatus _availability = AvailabilityStatus.available;
  double _radiusKm = 5;
  TimeOfDay _availableUntil = const TimeOfDay(hour: 20, minute: 0);
  WorkerVehicle _vehicle = WorkerVehicle.bike;
  bool _isSubmitting = false;
  bool _locating = false;
  double? _latitude;
  double? _longitude;
  String _locationLabel = '';

  @override
  void initState() {
    super.initState();
    _nameController.text = appState.pendingFullName ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationSearchController.dispose();
    super.dispose();
  }

  void _syncLocationLabelFromSearch() {
    final text = _locationSearchController.text.trim();
    if (text.isNotEmpty) {
      _locationLabel = text;
    }
  }

  String _locationLabelForSave() {
    _syncLocationLabelFromSearch();
    return _locationLabel.trim();
  }

  String get _stepTitle => switch (_step) {
        0 => 'What can you do?',
        1 => 'Gender',
        _ => 'Availability',
      };

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      final result = await DeviceLocation.current();
      if (!mounted) return;
      final label = await LocationResolver.readableLabel(
        places: appState.placesRepository,
        latitude: result.latitude,
        longitude: result.longitude,
      );
      if (!mounted) return;
      setState(() {
        _latitude = result.latitude;
        _longitude = result.longitude;
        _locationLabel = label;
        _locationSearchController.text =
            LocationLabel.isCoordinateOnly(label) ? '' : label;
        _locating = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _locating = false);
      showApiError(
        context,
        ApiException.network(error.toString().replaceFirst('Bad state: ', '')),
      );
    }
  }

  Future<void> _continue() async {
    if (_isSubmitting) return;

    if (_step == 0) {
      if (_nameController.text.trim().isEmpty) {
        showApiError(
          context,
          ApiException.network('Please enter your name'),
        );
        return;
      }
      if (_skills.isEmpty) {
        showApiError(
          context,
          ApiException.network('Pick at least one thing you can do'),
        );
        return;
      }
      appState.setPendingFullName(_nameController.text.trim());
      setState(() => _step = 1);
      return;
    }

    if (_step == 1) {
      setState(() => _step = 2);
      return;
    }

    final fullName = _nameController.text.trim();
    if (fullName.isEmpty) {
      showApiError(
        context,
        ApiException.network('Please enter your name'),
      );
      return;
    }
    if (_latitude == null || _longitude == null) {
      showApiError(
        context,
        ApiException.network(
          'Set your location with GPS or by searching and picking a suggestion',
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await appState.completeOnboarding(
        fullName: fullName,
        skills: encodeWorkerSkills(_skills),
        preferredCategories: preferredCategoriesFromSkills(_skills),
        preferredHomeCategories: _homeServices.toList(),
        gender: _gender,
        availabilityStatus: _availability,
        workRadiusKm: _radiusKm.round(),
        availableUntilMinutes:
            _availableUntil.hour * 60 + _availableUntil.minute,
        vehicle: _vehicle,
        latitude: _latitude,
        longitude: _longitude,
        locationLabel: _locationLabelForSave(),
      );
      if (mounted) context.go(AppRoutes.home);
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } catch (_) {
      if (mounted) {
        showApiError(context, ApiException.network('Unexpected error'));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _goBack() async {
    if (_step > 0) {
      setState(() => _step -= 1);
      return;
    }
    await appState.signOut();
    if (mounted) context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_step + 1) / 3;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(_stepTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _goBack,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(
                value: progress,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                color: AppColors.accent,
              ),
              const SizedBox(height: 8),
              Text(
                'Step ${_step + 1} of 3',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: SingleChildScrollView(child: _buildStepBody()),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSubmitting ? null : _continue,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_step < 2 ? 'Continue' : 'Finish setup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 24),
            SkillsChecklist(
              selected: _skills,
              onChanged: (next) => setState(() {
                _skills
                  ..clear()
                  ..addAll(next);
              }),
            ),
            const SizedBox(height: 24),
            Text(
              'Also offer home help?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Optional — opt into Reliever Home jobs near you.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: HomeServiceType.values.map((type) {
                final selected = _homeServices.contains(type);
                return FilterChip(
                  label: Text(type.label),
                  selected: selected,
                  onSelected: (value) {
                    setState(() {
                      if (value) {
                        _homeServices.add(type);
                      } else {
                        _homeServices.remove(type);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gender preference matching',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Some shops prefer a gender for certain roles. You can skip this.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            ...WorkerGender.values.map(
              (g) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(g.label),
                trailing: Icon(
                  _gender == g
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color:
                      _gender == g ? AppColors.accent : AppColors.textSecondary,
                ),
                onTap: () => setState(() => _gender = g),
              ),
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'When and how far?',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Set availability, travel radius, and where you usually work.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<AvailabilityStatus>(
              initialValue: _availability,
              decoration: const InputDecoration(
                labelText: 'Availability',
                prefixIcon: Icon(Icons.event_available_outlined),
              ),
              items: AvailabilityStatus.values
                  .map(
                    (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _availability = value);
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Available until'),
              subtitle: Text(_availableUntil.format(context)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: _availableUntil,
                );
                if (picked != null) setState(() => _availableUntil = picked);
              },
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<WorkerVehicle>(
              initialValue: _vehicle,
              decoration: const InputDecoration(
                labelText: 'Vehicle',
                prefixIcon: Icon(Icons.two_wheeler_outlined),
              ),
              items: WorkerVehicle.values
                  .map((v) => DropdownMenuItem(value: v, child: Text(v.label)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _vehicle = value);
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Can travel: ${_radiusKm.round()} km',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Slider(
              value: _radiusKm,
              min: 1,
              max: 50,
              divisions: 49,
              activeColor: AppColors.accent,
              label: '${_radiusKm.round()} km',
              onChanged: (value) => setState(() => _radiusKm = value),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your location',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Text(
              'Used for nearby jobs and shift alerts. Tap Use my location, '
              'or search your area and pick a suggestion from the list.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _locating ? null : _useMyLocation,
                icon: _locating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label:
                    Text(_locating ? 'Getting location…' : 'Use my location'),
              ),
            ),
            const SizedBox(height: 12),
            PlaceSearchField(
              placesRepository: appState.placesRepository,
              controller: _locationSearchController,
              labelText: 'Search your work area',
              helperText: 'Pick a suggestion to pin coordinates',
              onManualEdit: () {
                setState(_syncLocationLabelFromSearch);
              },
              onPlaceSelected: (place) {
                if (place.latitude == null || place.longitude == null) return;
                final label = placeDisplayAddress(place);
                setState(() {
                  _latitude = place.latitude;
                  _longitude = place.longitude;
                  _locationLabel =
                      label.isNotEmpty ? label : _locationSearchController.text;
                });
              },
            ),
            if (_latitude != null && _longitude != null) ...[
              const SizedBox(height: 12),
              Text(
                LocationLabel.displayText(
                  _locationLabel,
                  latitude: _latitude,
                  longitude: _longitude,
                ),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
          ],
        );
    }
  }
}
