import 'package:flutter/material.dart';

import '../app_colors.dart';

/// Avatar bulat pengguna: menampilkan foto profil jika tersedia,
/// atau lingkaran inisial dari nama depan bila tidak memiliki foto profil.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.size = 28,
    this.showCobaltRing = false,
    this.useFirstNameInitialOnly = false,
  });

  final String name;
  final String? avatarUrl;
  final double size;
  final bool showCobaltRing;
  final bool useFirstNameInitialOnly;

  static String firstNameOf(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : '-';
  }

  static String initialsOf(
    String fullName, {
    bool firstNameOnly = false,
  }) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (firstNameOnly) {
      return parts.first[0].toUpperCase();
    }
    return parts.take(2).map((w) => w[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = avatarUrl != null && avatarUrl!.trim().isNotEmpty;
    final initials = initialsOf(name, firstNameOnly: useFirstNameInitialOnly);
    final fontSize = (size * 0.42).clamp(10.0, 18.0);

    final inner = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.cobaltSoft,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasPhoto
          ? _buildPhoto(initials, fontSize)
          : _initialText(initials, fontSize),
    );

    if (!showCobaltRing) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.cobaltBorder,
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: inner,
      );
    }

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2.2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.cobalt, width: 1.6),
      ),
      child: inner,
    );
  }

  Widget _buildPhoto(String fallbackInitials, double fontSize) {
    final src = avatarUrl!.trim();
    if (src.startsWith('assets/')) {
      return Image.asset(
        src,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _initialText(fallbackInitials, fontSize),
      );
    }
    return Image.network(
      src,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _initialText(fallbackInitials, fontSize),
    );
  }

  Widget _initialText(String initials, double fontSize) {
    return Text(
      initials,
      style: TextStyle(
        color: AppColors.cobalt,
        fontWeight: FontWeight.w500,
        fontSize: fontSize,
        height: 1.0,
      ),
    );
  }
}
