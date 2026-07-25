import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../models/models.dart';

Future<JobFilters?> showJobFiltersSheet(
  BuildContext context, {
  required JobFilters initial,
}) {
  return showModalBottomSheet<JobFilters>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _JobFiltersSheet(initial: initial),
  );
}

class _JobFiltersSheet extends StatefulWidget {
  const _JobFiltersSheet({required this.initial});

  final JobFilters initial;

  @override
  State<_JobFiltersSheet> createState() => _JobFiltersSheetState();
}

class _JobFiltersSheetState extends State<_JobFiltersSheet> {
  late BusinessType? _category;
  late double? _maxDistance;
  late final TextEditingController _minPayController;
  late bool _urgentOnly;

  @override
  void initState() {
    super.initState();
    _category = widget.initial.category;
    _maxDistance = widget.initial.maxDistanceKm?.toDouble();
    _minPayController = TextEditingController(
      text: widget.initial.minPay?.toString() ?? '',
    );
    _urgentOnly = widget.initial.urgentOnly;
  }

  @override
  void dispose() {
    _minPayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Filters',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _category = null;
                    _maxDistance = null;
                    _minPayController.clear();
                    _urgentOnly = false;
                  });
                },
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<BusinessType?>(
            initialValue: _category,
            decoration: const InputDecoration(
              labelText: 'Category',
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: [
              const DropdownMenuItem<BusinessType?>(
                value: null,
                child: Text('Any category'),
              ),
              ...BusinessType.values.map(
                (t) => DropdownMenuItem(value: t, child: Text(t.label)),
              ),
            ],
            onChanged: (value) => setState(() => _category = value),
          ),
          const SizedBox(height: 16),
          Text(
            _maxDistance == null
                ? 'Max distance: any'
                : 'Max distance: ${_maxDistance!.round()} km',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: _maxDistance ?? 25,
                  min: 1,
                  max: 50,
                  divisions: 49,
                  activeColor: AppColors.accent,
                  onChanged: (value) => setState(() => _maxDistance = value),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _maxDistance = null),
                child: const Text('Any'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _minPayController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Minimum pay (₹/hr)',
              prefixIcon: Icon(Icons.currency_rupee),
              hintText: 'Optional',
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Urgent only'),
            subtitle: const Text('Show emergency shifts first'),
            activeThumbColor: AppColors.urgent,
            value: _urgentOnly,
            onChanged: (value) => setState(() => _urgentOnly = value),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                final minPayText = _minPayController.text.trim();
                Navigator.pop(
                  context,
                  JobFilters(
                    category: _category,
                    maxDistanceKm: _maxDistance?.round(),
                    minPay: minPayText.isEmpty ? null : int.tryParse(minPayText),
                    urgentOnly: _urgentOnly,
                  ),
                );
              },
              child: const Text('Apply filters'),
            ),
          ),
        ],
      ),
    );
  }
}
