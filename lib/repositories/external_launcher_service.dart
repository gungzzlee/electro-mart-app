import 'package:url_launcher/url_launcher.dart';

/// Abstraksi untuk membuka aplikasi telepon dan email bawaan perangkat.
abstract interface class ExternalLauncherService {
  Future<bool> callPhone(String phone);
  Future<bool> sendEmail(String email);
}

class UrlLauncherExternalService implements ExternalLauncherService {
  @override
  Future<bool> callPhone(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return false;
    final uri = Uri(scheme: 'tel', path: cleaned);
    return launchUrl(uri);
  }

  @override
  Future<bool> sendEmail(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri(scheme: 'mailto', path: trimmed);
    return launchUrl(uri);
  }
}
