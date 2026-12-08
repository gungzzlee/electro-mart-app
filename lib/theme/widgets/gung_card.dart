import 'package:flutter/material.dart';

import '../app_colors.dart';

/// Kartu putih semi-transparan (opacity 70-90%), border putih, radius 24,
/// dan bayangan halus tanpa BackdropFilter agar scroll tetap ringan.
class GungCard extends StatelessWidget {
  const GungCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.opacity = 0.84,
    this.radius = 24,
    this.onTap,
    this.borderColor = AppColors.cardBorder,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double opacity;
  final double radius;
  final VoidCallback? onTap;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final safeOpacity = opacity.clamp(0.70, 0.90);
    final borderRadius = BorderRadius.circular(radius);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: safeOpacity),
        borderRadius: borderRadius,
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: borderRadius,
                child: Padding(
                  padding: padding,
                  child: child,
                ),
              )
            : Padding(
                padding: padding,
                child: child,
              ),
      ),
    );
  }
}

/// Kartu sorotan cobalt (#2453FF + #EAEFFF) untuk metrik utama atau ringkasan penting.
class GungCobaltCard extends StatelessWidget {
  const GungCobaltCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF3461FF),
            AppColors.cobalt,
            AppColors.cobaltDark,
          ],
        ),
        borderRadius: borderRadius,
        border: Border.all(
          color: AppColors.cobaltSoft.withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cobaltShadow,
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: borderRadius,
                splashColor: Colors.white.withValues(alpha: 0.16),
                highlightColor: Colors.white.withValues(alpha: 0.08),
                child: Padding(
                  padding: padding,
                  child: child,
                ),
              )
            : Padding(
                padding: padding,
                child: child,
              ),
      ),
    );
  }
}

/// Kartu glass biru (gradasi putih ke #EAEFFF + pendar cobalt di pojok kanan atas)
/// tanpa BackdropFilter agar scroll daftar tetap lancar.
class GungBlueGlassCard extends StatelessWidget {
  const GungBlueGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.dimmed = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool dimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dimmed
              ? [
                  Colors.white.withValues(alpha: 0.72),
                  AppColors.cobaltSoft.withValues(alpha: 0.55),
                ]
              : [
                  Colors.white.withValues(alpha: 0.92),
                  AppColors.cobaltSoft.withValues(alpha: 0.88),
                ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.88),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.cobalt.withValues(alpha: dimmed ? 0.04 : 0.08),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            Positioned(
              top: -42,
              right: -36,
              width: 150,
              height: 150,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        AppColors.cobalt.withValues(alpha: dimmed ? 0.06 : 0.14),
                        AppColors.cobaltSoft.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              borderRadius: borderRadius,
              child: onTap != null
                  ? InkWell(
                      onTap: onTap,
                      borderRadius: borderRadius,
                      child: Padding(
                        padding: padding,
                        child: child,
                      ),
                    )
                  : Padding(
                      padding: padding,
                      child: child,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
