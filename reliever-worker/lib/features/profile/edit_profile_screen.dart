import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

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
import '../../widgets/skills_checklist.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _locationSearchController;
  late Set<WorkerSkill> _skills;
  late Set<HomeServiceType> _homeServices;
  late WorkerGender _gender;
  late AvailabilityStatus _availability;
  late double _radiusKm;
  late TimeOfDay _availableUntil;
  late WorkerVehicle _vehicle;
  double? _latitude;
  double? _longitude;
  String _locationLabel = 'Not set';
  bool _saving = false;
  bool _locating = false;
  bool _editingLocation = false;
  bool _resolvingAddress = false;
  bool _uploadingPhoto = false;
  bool _uploadingAadhaar = false;
  late final String _initialLocationLabel;
  late final double? _initialLatitude;
  late final double? _initialLongitude;
  final ImagePicker _picker = ImagePicker();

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
    _skills = parseWorkerSkills(p?.skills ?? '');
    _homeServices = {...(p?.preferredHomeCategories ?? const <HomeServiceType>[])};
    _gender = p?.gender ?? WorkerGender.unspecified;
    _availability = p?.availabilityStatus ?? AvailabilityStatus.available;
    _radiusKm = (p?.workRadiusKm ?? 5).toDouble();
    final untilMins = p?.availableUntilMinutes ?? (20 * 60);
    _availableUntil = TimeOfDay(hour: untilMins ~/ 60, minute: untilMins % 60);
    _vehicle = p?.vehicle ?? WorkerVehicle.bike;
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
    if (name.isEmpty || _skills.isEmpty) {
      showApiError(
        context,
        ApiException.network('Name and at least one skill are required'),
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
      if (mounted) context.pop();
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<ImageSource?> _pickSource() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadProfilePhoto() async {
    if (_uploadingPhoto) return;
    final source = await _pickSource();
    if (source == null || !mounted) return;
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      setState(() => _uploadingPhoto = true);
      final bytes = await file.readAsBytes();
      final name = file.name.toLowerCase();
      final contentType = name.endsWith('.png')
          ? 'image/png'
          : name.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
      await appState.uploadProfilePhoto(
        bytes: bytes,
        fileName: file.name.isEmpty ? 'profile.jpg' : file.name,
        contentType: contentType,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated')),
        );
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } catch (error) {
      if (mounted) {
        showApiError(context, ApiException.network(error.toString()));
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _removeProfilePhoto() async {
    if (_uploadingPhoto) return;
    setState(() => _uploadingPhoto = true);
    try {
      await appState.deleteProfilePhoto();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo removed')),
        );
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _uploadAadhaar() async {
    if (_uploadingAadhaar) return;
    final source = await _pickSource();
    if (source == null || !mounted) return;
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 90,
      );
      if (file == null) return;
      setState(() => _uploadingAadhaar = true);
      final bytes = await file.readAsBytes();
      final name = file.name.toLowerCase();
      final contentType = name.endsWith('.png')
          ? 'image/png'
          : name.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
      await appState.uploadAadhaar(
        bytes: bytes,
        fileName: file.name.isEmpty ? 'aadhaar.jpg' : file.name,
        contentType: contentType,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aadhaar uploaded for verification')),
        );
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } catch (error) {
      if (mounted) {
        showApiError(context, ApiException.network(error.toString()));
      }
    } finally {
      if (mounted) setState(() => _uploadingAadhaar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = appState.profile;
    final photoUrl = profile?.profilePhotoUrl;
    final aadhaarStatus =
        profile?.aadhaarVerificationStatus ?? AadhaarVerificationStatus.notSubmitted;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Edit profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  backgroundImage:
                      photoUrl != null && photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                  child: _uploadingPhoto
                      ? const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : (photoUrl == null || photoUrl.isEmpty)
                          ? const Icon(
                              Icons.person_outline,
                              size: 40,
                              color: AppColors.primary,
                            )
                          : null,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: _uploadingPhoto ? null : _uploadProfilePhoto,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(
                        photoUrl == null || photoUrl.isEmpty
                            ? 'Add photo'
                            : 'Change photo',
                      ),
                    ),
                    if (photoUrl != null && photoUrl.isNotEmpty)
                      TextButton(
                        onPressed: _uploadingPhoto ? null : _removeProfilePhoto,
                        child: const Text('Remove'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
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
          const SizedBox(height: 20),
          Text(
            'Home help (optional)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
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
          const SizedBox(height: 20),
          Text(
            'Can travel: ${_radiusKm.round()} km',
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
          const SizedBox(height: 28),
          const Text(
            'Aadhaar verification',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            profile?.hasAadhaar == true
                ? 'Status: ${aadhaarStatus.label}'
                : 'Upload a clear photo of your Aadhaar for Trusted Worker verification.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _uploadingAadhaar ? null : _uploadAadhaar,
            icon: _uploadingAadhaar
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.badge_outlined),
            label: Text(
              _uploadingAadhaar
                  ? 'Uploading…'
                  : profile?.hasAadhaar == true
                      ? 'Replace Aadhaar photo'
                      : 'Upload Aadhaar photo',
            ),
          ),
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
