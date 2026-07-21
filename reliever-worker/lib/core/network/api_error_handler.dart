import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'api_exception.dart';

void showApiError(BuildContext context, Object error) {
  final message = error is ApiException
      ? error.displayMessage
      : 'Something went wrong. Please try again.';

  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..clearSnackBars()
    ..clearMaterialBanners()
    ..showMaterialBanner(
      MaterialBanner(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        leading: const Icon(Icons.error_outline, color: AppColors.urgent),
        backgroundColor: const Color(0xFFFEE2E2),
        content: Text(
          message,
          style: const TextStyle(
            color: Color(0xFF7F1D1D),
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
        actions: [
          TextButton(
            onPressed: messenger.hideCurrentMaterialBanner,
            child: const Text(
              'OK',
              style: TextStyle(
                color: AppColors.urgent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
}

void clearApiErrors(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..clearMaterialBanners();
}
