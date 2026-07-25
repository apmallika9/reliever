import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/place_search_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _ownerNameController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _localityController = TextEditingController();
  final _phoneController = TextEditingController();
  BusinessType _businessType = BusinessType.grocery;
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

  void _applyProfile(BusinessProfile profile) {
    _ownerNameController.text = profile.ownerName;
    _businessNameController.text = profile.business.name;
    _addressController.text = profile.business.address;
    _localityController.text = profile.business.locality;
    _phoneController.text = profile.phone.isNotEmpty
        ? profile.phone
        : (appState.phone ?? '');
    _businessType = profile.business.type;
    _latitude = profile.business.latitude;
    _longitude = profile.business.longitude;
  }

  @override
  void dispose() {
    _ownerNameController.dispose();
    _businessNameController.dispose();
    _addressController.dispose();
    _localityController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;

    final ownerName = _ownerNameController.text.trim();
    final businessName = _businessNameController.text.trim();
    final address = _addressController.text.trim();
    final locality = _localityController.text.trim();

    if (ownerName.isEmpty ||
        businessName.isEmpty ||
        address.isEmpty ||
        locality.isEmpty) {
      setState(() => _formError = 'Please fill in all required fields');
      return;
    }

    setState(() {
      _saving = true;
      _formError = null;
    });

    try {
      await appState.updateProfile(
        ownerName: ownerName,
        businessName: businessName,
        businessType: _businessType,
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
        title: const Text('Business Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.profile),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _ownerNameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Owner name *',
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
            controller: _businessNameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Business name *',
              prefixIcon: Icon(Icons.store_outlined),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<BusinessType>(
            key: ValueKey(_businessType),
            initialValue: _businessType,
            decoration: const InputDecoration(
              labelText: 'Business type *',
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: BusinessType.values
                .map(
                  (type) => DropdownMenuItem(
                    value: type,
                    child: Text(type.label),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _businessType = value);
            },
          ),
          const SizedBox(height: 16),
          PlaceSearchField(
            placesRepository: appState.placesRepository,
            controller: _addressController,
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
          const SizedBox(height: 8),
          Text(
            'Phone stays linked to your account for sign-in.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}
