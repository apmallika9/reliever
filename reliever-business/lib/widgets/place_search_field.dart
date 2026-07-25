import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/places_repository.dart';

typedef PlaceSelected = void Function(PlaceDetails place);

/// Business address field with Google Places autocomplete (via backend proxy).
class PlaceSearchField extends StatefulWidget {
  const PlaceSearchField({
    super.key,
    required this.placesRepository,
    required this.onPlaceSelected,
    this.controller,
    this.onManualEdit,
    this.labelText = 'Business address *',
    this.helperText,
    this.enabled = true,
    this.maxLines = 2,
  });

  final PlacesRepository placesRepository;
  final PlaceSelected onPlaceSelected;
  final TextEditingController? controller;
  final VoidCallback? onManualEdit;
  final String labelText;
  final String? helperText;
  final bool enabled;
  final int maxLines;

  @override
  State<PlaceSearchField> createState() => _PlaceSearchFieldState();
}

class _PlaceSearchFieldState extends State<PlaceSearchField> {
  TextEditingController? _ownedController;
  Timer? _debounce;
  bool _searching = false;
  bool _suppressSearch = false;
  String? _error;
  List<PlaceSuggestion> _suggestions = [];

  TextEditingController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _ownedController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ownedController?.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    widget.onManualEdit?.call();
    if (_suppressSearch) return;

    _debounce?.cancel();
    setState(() => _error = null);
    if (value.trim().length < 2) {
      setState(() => _suggestions = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _search(value.trim());
    });
  }

  Future<void> _search(String query) async {
    setState(() => _searching = true);
    try {
      final result = await widget.placesRepository.autocomplete(query);
      if (!mounted) return;
      setState(() {
        _suggestions = result.suggestions;
        _searching = false;
        if (!result.configured) {
          _error =
              'Maps search unavailable — set RELIEVER_GOOGLE_MAPS_API_KEY and restart the backend, or type the address manually.';
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _suggestions = [];
        _error = error.displayMessage;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _suggestions = [];
        _error = 'Unable to search places';
      });
    }
  }

  Future<void> _select(PlaceSuggestion suggestion) async {
    setState(() {
      _searching = true;
      _suggestions = [];
      _suppressSearch = true;
      _controller.text = suggestion.description;
    });
    try {
      final details = await widget.placesRepository.details(suggestion.placeId);
      if (!mounted) return;
      _controller.text = details.addressLine.isNotEmpty
          ? details.addressLine
          : details.formattedAddress;
      widget.onPlaceSelected(details);
      setState(() {
        _searching = false;
        _suppressSearch = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _suppressSearch = false;
        _error = error.displayMessage;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _suppressSearch = false;
        _error = 'Unable to load place details';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          enabled: widget.enabled,
          maxLines: widget.maxLines,
          textCapitalization: TextCapitalization.sentences,
          onChanged: _onChanged,
          decoration: InputDecoration(
            labelText: widget.labelText,
            hintText: 'Start typing to search Google Maps',
            helperText: widget.helperText,
            prefixIcon: const Icon(Icons.location_on_outlined),
            suffixIcon: _searching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const Icon(Icons.search, size: 20),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
        if (_suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _suggestions.length.clamp(0, 6),
              separatorBuilder: (context, index) => Divider(
                height: 1,
                color: Colors.black.withValues(alpha: 0.06),
              ),
              itemBuilder: (context, index) {
                final suggestion = _suggestions[index];
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.place_outlined, size: 20),
                  title: Text(
                    suggestion.mainText,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: suggestion.secondaryText.isEmpty
                      ? null
                      : Text(suggestion.secondaryText),
                  onTap: () => _select(suggestion),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
