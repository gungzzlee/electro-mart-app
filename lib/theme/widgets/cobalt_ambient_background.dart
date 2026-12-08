import 'package:flutter/material.dart';

import '../app_colors.dart';

/// Latar #F5F5F5 dengan pendar cobalt sangat lembut di bagian atas layar.
class CobaltAmbientBackground extends StatelessWidget {
  const CobaltAmbientBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -120,
            left: -40,
            right: -40,
            height: 360,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.35),
                    radius: 0.95,
                    colors: [
                      AppColors.cobalt.withValues(alpha: 0.11),
                      AppColors.cobaltSoft.withValues(alpha: 0.45),
                      AppColors.background.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
