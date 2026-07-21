import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../core/location/device_location.dart';
import '../../core/location/location_label.dart';
import '../../core/location/location_resolver.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../data/repositories/places_repository.dart';
import '../../widgets/place_search_field.dart';
import '../../widgets/saved_location_card.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _skillsController;
  late final TextEditingController _locationSearchController;
  late Set<ShopType> _categories;
  late WorkerGender _gender;
  late AvailabilityStatus _availability;
  late double _radiusKm;
  double? _latitude;
  double? _longitude;
  String _locationLabel = 'Not set';
  bool _saving = false;
  bool _locating = false;
  bool _editingLocation = false;
  bool _resolvingAddress = false;
  late final String _initialLocationLabel;
  late final double? _initialLatitude;
  late final double? _initialLongitude;

  bool get _hasSavedLocation => _latitude != null && _longitude != null;

  String get _displayLocationLabel => LocationLabel.displayText(
        _locationLabel,
        latitude: _latitude,
        longitude: _longitude,
      );

  @override
  void initState() {
    super.initState();
    final p = appState.profile;
    _nameController = TextEditingController(text: p?.fullName ?? '');
    _skillsController = TextEditingController(text: p?.skills ?? '');
    _categories = {...?p?.preferredCategories};
    _gender = p?.gender ?? WorkerGender.unspecified;
    _availability = p?.availabilityStatus ?? AvailabilityStatus.available;
    _radiusKm = (p?.workRadiusKm ?? 5).toDouble();
    _latitude = p?.latitude;
    _longitude = p?.longitude;
    if (p?.locationLabel != null && p!.locationLabel!.trim().isNotEmpty) {
      _locationLabel = p.locationLabel!.trim();
    } else if (_latitude != null && _longitude != null) {
      _locationLabel = 'Pinned location';
    }
    _locationSearchController = TextEditingController(
      text: _locationLabel == 'Not set' || _locationLabel == 'Pinned location'
          ? ''
          : _locationLabel,
    );
    _initialLocationLabel = _locationLabel;
    _initialLatitude = _latitude;
    _initialLongitude = _longitude;
    _editingLocation = !_hasSavedLocation;
    _resolveSavedAddressIfNeeded();
  }

  Future<void> _resolveSavedAddressIfNeeded() async {
    if (_latitude == null || _longitude == null) return;
    if (!LocationLabel.shouldResolveAddress(_locationLabel)) return;

    setState(() => _resolvingAddress = true);
    try {
      final address = await LocationResolver.readableLabel(
        places: appState.placesRepository,
        latitude: _latitude!,
        longitude: _longitude!,
      );
      if (!mounted) return;
      setState(() {
        _locationLabel = address;
        _locationSearchController.text =
            LocationLabel.isCoordinateOnly(address) ? '' : address;
        _resolvingAddress = false;
      });
    } catch (_) {
      if (mounted) setState(() => _resolvingAddress = false);
    }
  }

  void _startLocationEdit() {
    setState(() => _editingLocation = true);
  }

  void _cancelLocationEdit() {
    setState(() {
      _editingLocation = false;
      _locationLabel = _initialLocationLabel;
      _latitude = _initialLatitude;
      _longitude = _initialLongitude;
      _locationSearchController.text =
          _initialLocationLabel == 'Not set' ||
                  _initialLocationLabel == 'Pinned location'
              ? ''
              : _initialLocationLabel;
    });
  }

  void _syncLocationLabelFromSearch() {
    final text = _locationSearchController.text.trim();
    if (text.isNotEmpty) {
      _locationLabel = text;
    }
  }

  String? _locationLabelForSave() {
    _syncLocationLabelFromSearch();
    final label = _locationLabel.trim();
    if (label.isEmpty || label == 'Not set' || label == 'Pinned location') {
      return null;
    }
    if (LocationLabel.isCoordinateOnly(label)) {
      return label;
    }
    return label;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skillsController.dispose();
    _locationSearchController.dispose();
    super.dispose();
  }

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

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    final skills = _skillsController.text.trim();
    if (name.isEmpty || skills.isEmpty || _categories.isEmpty) {
      showApiError(
        context,
        ApiException.network(
          'Name, skills, and at least one category are required',
        ),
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

    setState(() => _saving = true);
    try {
      await appState.updateProfile(
        fullName: name,
        skills: skills,
        preferredCategories: _categories.toList(),
        gender: _gender,
        availabilityStatus: _availability,
        workRadiusKm: _radiusKm.round(),
        latitude: _latitude,
        longitude: _longitude,
        locationLabel: _locationLabelForSave(),
      );
      if (mounted) context.pop();
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Edit profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _skillsController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Skills',
              helperText: 'Used when matching shift skill requirements',
              prefixIcon: Icon(Icons.handyman_outlined),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Preferred categories',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          const Text(
            'Shifts outside these categories are filtered out',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ShopType.values.map((type) {
              final selected = _categories.contains(type);
              return FilterChip(
                label: Text(type.label),
                selected: selected,
                selectedColor: AppColors.accent.withValues(alpha: 0.18),
                checkmarkColor: AppColors.accent,
                onSelected: (value) {
                  setState(() {
                    if (value) {
                      _categories.add(type);
                    } else {
                      _categories.remove(type);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<WorkerGender>(
            initialValue: _gender,
            decoration: const InputDecoration(
              labelText: 'Gender',
              helperText: 'Honors shop gender preferences on shifts',
              prefixIcon: Icon(Icons.wc_outlined),
            ),
            items: WorkerGender.values
                .map((g) => DropdownMenuItem(value: g, child: Text(g.label)))
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _gender = value);
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<AvailabilityStatus>(
            initialValue: _availability,
            decoration: const InputDecoration(
              labelText: 'Availability',
              helperText: 'Unavailable workers are skipped for new job alerts',
              prefixIcon: Icon(Icons.event_available_outlined),
            ),
            items: AvailabilityStatus.values
                .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _availability = value);
            },
          ),
          const SizedBox(height: 20),
          Text(
            'Work radius: ${_radiusKm.round()} km',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          const Text(
            'Only shops within this distance of your pinned location',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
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
            'Your location *',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          const Text(
            'Use GPS or search your area and pick a suggestion from the list.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          if (!_editingLocation && _hasSavedLocation)
            SavedLocationCard(
              address: _displayLocationLabel,
              resolving: _resolvingAddress,
              onChange: _startLocationEdit,
            )
          else ...[
            OutlinedButton.icon(
              onPressed: _locating ? null : _useMyLocation,
              icon: _locating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: Text(_locating ? 'Getting location…' : 'Use my location'),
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
            if (_hasSavedLocation) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _cancelLocationEdit,
                  child: const Text('Cancel location change'),
                ),
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                _displayLocationLabel,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              if (LocationLabel.isCoordinateOnly(_locationLabel)) ...[
                const SizedBox(height: 6),
                const Text(
                  'No street address from GPS. Search your area and pick a suggestion.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save changes'),
          ),
        ],
      ),
    );
  }
}
