import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../app_colors.dart';

/// Ruang aman bawah agar konten scrollable terakhir tidak tertutup bottom nav melayang.
const double kFloatingBottomNavSpace = 104.0;

/// Menghitung padding bawah efektif termasuk area aman sistem.
double floatingNavBottomPadding(BuildContext context) {
  return kFloatingBottomNavSpace + MediaQuery.paddingOf(context).bottom;
}

/// Bottom nav melayang berbentuk kapsul blur berisi 5 tombol bulat Phosphor Icons:
/// Dashboard (squares-four), Pesanan (receipt), Tambah produk (plus, cobalt),
/// Produk (package), Pelanggan (users-three).
class FloatingCapsuleBottomNav extends StatelessWidget {
  const FloatingCapsuleBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelectBranch,
    required this.onAddProduct,
  });

  /// Indeks branch aktif: 0 = Dashboard, 1 = Pesanan, 2 = Produk, 3 = Pelanggan.
  final int currentIndex;
  final ValueChanged<int> onSelectBranch;
  final VoidCallback onAddProduct;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18111111),
                  blurRadius: 26,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.navSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.95),
                      width: 1.3,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _NavCircleButton(
                        key: const Key('nav_dashboard'),
                        tooltip: 'Dashboard',
                        regularIcon: PhosphorIconsRegular.squaresFour,
                        fillIcon: PhosphorIconsFill.squaresFour,
                        isSelected: currentIndex == 0,
                        onTap: () => onSelectBranch(0),
                      ),
                      _NavCircleButton(
                        key: const Key('nav_orders'),
                        tooltip: 'Pesanan',
                        regularIcon: PhosphorIconsRegular.receipt,
                        fillIcon: PhosphorIconsFill.receipt,
                        isSelected: currentIndex == 1,
                        onTap: () => onSelectBranch(1),
                      ),
                      _CenterAddButton(
                        key: const Key('nav_add_product'),
                        tooltip: 'Tambah produk',
                        onTap: onAddProduct,
                      ),
                      _NavCircleButton(
                        key: const Key('nav_products'),
                        tooltip: 'Produk',
                        regularIcon: PhosphorIconsRegular.package,
                        fillIcon: PhosphorIconsFill.package,
                        isSelected: currentIndex == 2,
                        onTap: () => onSelectBranch(2),
                      ),
                      _NavCircleButton(
                        key: const Key('nav_customers'),
                        tooltip: 'Pelanggan',
                        regularIcon: PhosphorIconsRegular.usersThree,
                        fillIcon: PhosphorIconsFill.usersThree,
                        isSelected: currentIndex == 3,
                        onTap: () => onSelectBranch(3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavCircleButton extends StatelessWidget {
  const _NavCircleButton({
    super.key,
    required this.tooltip,
    required this.regularIcon,
    required this.fillIcon,
    required this.isSelected,
    required this.onTap,
  });

  final String tooltip;
  final IconData regularIcon;
  final IconData fillIcon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.activeBlack : Colors.transparent,
              ),
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.84, end: 1.0).animate(anim),
                    child: child,
                  ),
                ),
                child: Icon(
                  isSelected ? fillIcon : regularIcon,
                  key: ValueKey(isSelected),
                  size: 22,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CenterAddButton extends StatelessWidget {
  const _CenterAddButton({
    super.key,
    required this.tooltip,
    required this.onTap,
  });

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.cobalt,
            boxShadow: [
              BoxShadow(
                color: AppColors.cobaltShadow,
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  PhosphorIconsBold.plus,
                  size: 23,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
