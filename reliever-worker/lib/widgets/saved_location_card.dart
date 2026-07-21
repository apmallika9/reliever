import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Read-only saved work location with a change action.
class SavedLocationCard extends StatelessWidget {
  const SavedLocationCard({
    super.key,
    required this.address,
    required this.onChange,
    this.resolving = false,
  });

  final String address;
  final VoidCallback onChange;
  final bool resolving;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.place_outlined,
                size: 22,
                color: AppColors.accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: resolving
                    ? const Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Looking up address…',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        address,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: resolving ? null : onChange,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Change location'),
            ),
          ),
        ],
      ),
    );
  }
}
