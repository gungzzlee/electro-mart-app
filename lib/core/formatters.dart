import 'package:intl/intl.dart';

final NumberFormat _rupiahFormatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

final DateFormat _dateTimeFormatter = DateFormat('d MMM yyyy, HH:mm', 'id_ID');
final DateFormat _dateFormatter = DateFormat('d MMM yyyy', 'id_ID');

String formatRupiah(num amount) {
  return _rupiahFormatter.format(amount);
}

String formatTanggalID(DateTime dateTime) {
  return _dateTimeFormatter.format(dateTime.toLocal());
}

String formatTanggalSingkatID(DateTime dateTime) {
  return _dateFormatter.format(dateTime.toLocal());
}

String slugify(String input) {
  final lower = input.trim().toLowerCase();
  final replaced = lower.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  return replaced.replaceAll(RegExp(r'^-+|-+$'), '');
}
