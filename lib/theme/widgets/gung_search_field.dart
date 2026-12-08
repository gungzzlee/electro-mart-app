import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../app_colors.dart';

/// Kolom pencarian membulat dengan background putih semi-transparan dan bayangan halus.
class GungSearchField extends StatelessWidget {
  const GungSearchField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    this.onClear,
    this.queryText = '',
  });

  final Key? fieldKey;
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  final String queryText;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: TextField(
        key: fieldKey,
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hintText,
          fillColor: Colors.white.withValues(alpha: 0.88),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          prefixIcon: Icon(
            PhosphorIconsRegular.magnifyingGlass,
            color: AppColors.textSecondary,
            size: 20,
          ),
          suffixIcon: queryText.isNotEmpty
              ? IconButton(
                  tooltip: 'Hapus pencarian',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(PhosphorIconsRegular.x, size: 18),
                  onPressed: () {
                    controller.clear();
                    if (onClear != null) {
                      onClear!();
                    } else {
                      onChanged('');
                    }
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide:
                const BorderSide(color: AppColors.cardBorder, width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide:
                const BorderSide(color: AppColors.cardBorder, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: const BorderSide(color: AppColors.cobalt, width: 1.5),
          ),
        ),
      ),
    );
  }
}
