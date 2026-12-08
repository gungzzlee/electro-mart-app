import 'package:flutter/material.dart';

import '../app_colors.dart';

/// Menampilkan modal bottom sheet bersama di atas root navigator (tidak tertutup
/// bottom nav) dengan tinggi minimal 50% layar agar terasa lega dan nyaman.
Future<T?> showGungBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double minHeightFactor = 0.54,
  double maxHeightFactor = 0.88,
}) {
  final screenHeight = MediaQuery.sizeOf(context).height;
  final minHeight = screenHeight * minHeightFactor.clamp(0.4, 0.8);
  final maxHeight = screenHeight * maxHeightFactor.clamp(0.55, 0.95);

  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final viewInsetsBottom = MediaQuery.viewInsetsOf(sheetContext).bottom;
      final safeBottom = MediaQuery.paddingOf(sheetContext).bottom;

      return Padding(
        padding: EdgeInsets.only(bottom: viewInsetsBottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: minHeight,
            maxHeight: maxHeight,
          ),
          child: Container(
            key: const Key('gung_bottom_sheet_container'),
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.98),
                  AppColors.cobaltSoft.withValues(alpha: 0.92),
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: const Border(
                top: BorderSide(color: Colors.white, width: 1.4),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F111111),
                  blurRadius: 28,
                  offset: Offset(0, -8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      safeBottom + 24,
                    ),
                    child: builder(sheetContext),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
