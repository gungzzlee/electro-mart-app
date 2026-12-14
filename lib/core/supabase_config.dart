import 'package:supabase_flutter/supabase_flutter.dart';

/// Konfigurasi koneksi Supabase untuk GUNG MART Admin.
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wqkiehuljkzfmyphtjyd.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_7FHrAKqv_NX-oNFTEpSpFg_l-7fOOIU',
  );

  static const String binderbyteApiKey = String.fromEnvironment(
    'BINDERBYTE_API_KEY',
    defaultValue: '',
  );

  static const String webApiBaseUrl = String.fromEnvironment(
    'WEB_API_URL',
    defaultValue: 'http://127.0.0.1:3000',
  );

  static const String productImagesBucket = 'product-images';

  static bool isInitialized = false;

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  static Future<void> ensureInitialized() async {
    if (!isConfigured || isInitialized) return;
    await Supabase.initialize(
      url: url,
      publishableKey: anonKey,
    );
    isInitialized = true;
  }
}
