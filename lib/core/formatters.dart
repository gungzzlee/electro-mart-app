import 'package:intl/intl.dart';

final NumberFormat _rupiahFormatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

final DateFormat _dateTimeFormatter = DateFormat('d MMM yyyy, HH:mm', 'id_ID');
final DateFormat _dateFormatter = DateFormat('d MMM yyyy', 'id_ID');
final DateFormat _timeFormatter = DateFormat('HH:mm', 'id_ID');

String formatRupiah(num amount) {
  return _rupiahFormatter.format(amount);
}

String formatTanggalID(DateTime dateTime) {
  return _dateTimeFormatter.format(dateTime.toLocal());
}

String formatTanggalSingkatID(DateTime dateTime) {
  return _dateFormatter.format(dateTime.toLocal());
}

String formatJamID(DateTime dateTime) {
  return _timeFormatter.format(dateTime.toLocal());
}

String formatCountdownDuration(Duration duration, {bool compact = false}) {
  final safe = duration.isNegative ? Duration.zero : duration;
  final totalSeconds = safe.inSeconds;
  final days = totalSeconds ~/ 86400;
  final hours = (totalSeconds % 86400) ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;

  String twoDigits(int n) => n.toString().padLeft(2, '0');
  final hhmmss = '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';

  if (days > 0) {
    return compact ? '${days}h $hhmmss' : '$days hari $hhmmss';
  }
  return hhmmss;
}

String slugify(String input) {
  final lower = input.trim().toLowerCase();
  final replaced = lower.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  return replaced.replaceAll(RegExp(r'^-+|-+$'), '');
}
