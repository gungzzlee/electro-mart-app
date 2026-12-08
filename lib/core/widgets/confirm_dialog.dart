import 'package:flutter/material.dart';

import '../../theme/widgets/confirm_bottom_sheet.dart';

/// Konfirmasi standar sebelum aksi penting (ubah status, arsipkan, nonaktifkan, keluar)
/// menggunakan bottom sheet bersama agar konsisten di seluruh layar.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Batal',
  bool isDestructive = false,
}) {
  return showConfirmBottomSheet(
    context,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    isDestructive: isDestructive,
  );
}
