import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Soft daylight wash behind app screens (cool sky → warm business light).
class AppAtmosphere extends StatelessWidget {
  const AppAtmosphere({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE4EEF8),
                AppColors.surface,
                AppColors.surfaceWarm,
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
        ),
        Positioned(
          top: -80,
          right: -60,
          child: IgnorePointer(
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent.withValues(alpha: 0.12),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -40,
          left: -40,
          child: IgnorePointer(
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE8D9C0).withValues(alpha: 0.35),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Full-bleed painted business-morning scene for the welcome hero.
class ShopMorningBackdrop extends StatelessWidget {
  const ShopMorningBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(
      painter: _ShopMorningPainter(),
      size: Size.infinite,
    );
  }
}

class _ShopMorningPainter extends CustomPainter {
  const _ShopMorningPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF7EB6E8),
          Color(0xFFC5DDF2),
          Color(0xFFF2E8D8),
        ],
        stops: [0.0, 0.45, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);

    // Soft sun.
    final sunCenter = Offset(size.width * 0.82, size.height * 0.18);
    canvas.drawCircle(
      sunCenter,
      48,
      Paint()..color = const Color(0xFFFFF3C4).withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      sunCenter,
      72,
      Paint()..color = const Color(0xFFFFE08A).withValues(alpha: 0.25),
    );

    // Ground / pavement.
    final groundTop = size.height * 0.62;
    canvas.drawRect(
      Rect.fromLTRB(0, groundTop, size.width, size.height),
      Paint()..color = const Color(0xFFD8D0C4),
    );

    // Storefront block.
    final shopLeft = size.width * 0.08;
    final shopRight = size.width * 0.72;
    final shopTop = size.height * 0.38;
    final shopBottom = groundTop + 8;
    final shopRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(shopLeft, shopTop, shopRight, shopBottom),
      const Radius.circular(8),
    );
    canvas.drawRRect(shopRect, Paint()..color = const Color(0xFF0A4D8C));

    // Awning stripes.
    final awningHeight = size.height * 0.07;
    final awningRect = Rect.fromLTRB(
      shopLeft - 8,
      shopTop - awningHeight * 0.35,
      shopRight + 8,
      shopTop + awningHeight,
    );
    final stripeW = awningRect.width / 8;
    for (var i = 0; i < 8; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          awningRect.left + i * stripeW,
          awningRect.top,
          stripeW + 0.5,
          awningRect.height,
        ),
        Paint()
          ..color = i.isEven
              ? const Color(0xFFE8F1FA)
              : const Color(0xFF1E88E5),
      );
    }

    // Windows.
    final windowPaint = Paint()..color = const Color(0xFFB8D4F0);
    final windowY = shopTop + size.height * 0.08;
    final windowH = size.height * 0.12;
    final windowW = (shopRight - shopLeft - 48) / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(shopLeft + 16, windowY, windowW, windowH),
        const Radius.circular(4),
      ),
      windowPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(shopLeft + 32 + windowW, windowY, windowW, windowH),
        const Radius.circular(4),
      ),
      windowPaint,
    );

    // Door.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          shopLeft + (shopRight - shopLeft) * 0.38,
          shopTop + size.height * 0.14,
          (shopRight - shopLeft) * 0.24,
          shopBottom - (shopTop + size.height * 0.14),
        ),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF073A6B),
    );

    // Distant figure suggestion (staff silhouette).
    final figureX = size.width * 0.78;
    final figureY = groundTop - 4;
    canvas.drawCircle(
      Offset(figureX, figureY - 52),
      10,
      Paint()..color = const Color(0xFF2A3A4A).withValues(alpha: 0.45),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(figureX, figureY - 28),
          width: 22,
          height: 36,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF2A3A4A).withValues(alpha: 0.4),
    );

    // Soft vignette toward bottom for text contrast.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.05),
            Colors.black.withValues(alpha: 0.45),
          ],
          stops: const [0.35, 0.55, 1.0],
        ).createShader(Offset.zero & size),
    );

    // Subtle sparkle / light flecks.
    final fleck = Paint()..color = Colors.white.withValues(alpha: 0.35);
    final rng = math.Random(7);
    for (var i = 0; i < 18; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height * 0.5;
      canvas.drawCircle(Offset(x, y), 1.2, fleck);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
