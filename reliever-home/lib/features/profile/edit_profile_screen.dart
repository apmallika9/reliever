import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../models/models.dart';
import '../../widgets/place_search_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _fullNameController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _localityController = TextEditingController();
  final _phoneController = TextEditingController();
  double? _latitude;
  double? _longitude;
  bool _saving = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    final profile = appState.profile;
    if (profile != null) {
      _applyProfile(profile);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await appState.loadProfile();
        if (!mounted || appState.profile == null) return;
        setState(() => _applyProfile(appState.profile!));
      });
    }
  }

  void _applyProfile(HomeProfile profile) {
    _fullNameController.text = profile.fullName;
    _displayNameController.text = profile.displayName;
    _addressController.text = profile.addressLine;
    _localityController.text = profile.locality;
    _phoneController.text =
        profile.phone.isNotEmpty ? profile.phone : (appState.phone ?? '');
    _latitude = profile.latitude;
    _longitude = profile.longitude;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _displayNameController.dispose();
    _addressController.dispose();
    _localityController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;

    final fullName = _fullNameController.text.trim();
    final displayName = _displayNameController.text.trim();
    final address = _addressController.text.trim();
    final locality = _localityController.text.trim();

    if (fullName.isEmpty ||
        displayName.isEmpty ||
        address.isEmpty ||
        locality.isEmpty) {
      setState(() => _formError = 'Please fill in all required fields');
      return;
    }
    if (_latitude == null || _longitude == null) {
      setState(
        () => _formError =
            'Pick a Google Maps suggestion so we can pin your home location',
      );
      return;
    }

    setState(() {
      _saving = true;
      _formError = null;
    });

    try {
      await appState.updateProfile(
        fullName: fullName,
        displayName: displayName,
        addressLine: address,
        locality: locality,
        latitude: _latitude,
        longitude: _longitude,
      );
      if (!mounted) return;
      context.go(AppRoutes.profile);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 403 || error.statusCode == 401) {
        showApiError(context, error);
        await appState.signOut();
        if (!mounted) return;
        context.go(AppRoutes.welcome);
        return;
      }
      showApiError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Home profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.profile),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _fullNameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Your name *',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            enabled: false,
            controller: _phoneController,
            decoration: const InputDecoration(
              labelText: 'Phone',
              helperText: 'Phone cannot be changed',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _displayNameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Home label *',
              prefixIcon: Icon(Icons.home_outlined),
            ),
          ),
          const SizedBox(height: 16),
          PlaceSearchField(
            placesRepository: appState.placesRepository,
            controller: _addressController,
            labelText: 'Home address *',
            helperText: _latitude != null && _longitude != null
                ? 'Pinned on map (${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)})'
                : 'Pick a suggestion to pin coordinates for nearby worker alerts',
            onManualEdit: () {
              setState(() {
                _latitude = null;
                _longitude = null;
              });
            },
            onPlaceSelected: (place) {
              setState(() {
                _localityController.text = place.locality;
                _latitude = place.latitude;
                _longitude = place.longitude;
              });
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _localityController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Locality *',
              prefixIcon: Icon(Icons.map_outlined),
            ),
          ),
          if (_formError != null) ...[
            const SizedBox(height: 12),
            Text(
              _formError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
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
