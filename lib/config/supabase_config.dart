import 'package:shared_preferences/shared_preferences.dart';

class SupabaseConfig {
  // Pre-configured for the FocusState Supabase project (publishable key is safe for clients).
  // Can be overridden via --dart-define or inside Settings -> Cloud Sync.
  static const String defaultUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://seukhrohrsazddfemazt.supabase.co',
  );
  static const String defaultAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_au2GigQOloIU87w4-d09mA_CrGDdRso',
  );

  static const String androidRedirectUri = 'com.flowstate.app://login-callback/';

  static const String _urlKey = 'flowstate_supabase_url';
  static const String _anonKeyKey = 'flowstate_supabase_anon_key';

  final String url;
  final String anonKey;

  const SupabaseConfig({
    required this.url,
    required this.anonKey,
  });

  bool get isConfigured => url.trim().isNotEmpty && anonKey.trim().isNotEmpty;

  static Future<SupabaseConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_urlKey)?.trim() ?? '';
    final savedKey = prefs.getString(_anonKeyKey)?.trim() ?? '';
    return SupabaseConfig(
      url: savedUrl.isNotEmpty ? savedUrl : defaultUrl.trim(),
      anonKey: savedKey.isNotEmpty ? savedKey : defaultAnonKey.trim(),
    );
  }

  static Future<void> save({required String url, required String anonKey}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, url.trim());
    await prefs.setString(_anonKeyKey, anonKey.trim());
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_urlKey);
    await prefs.remove(_anonKeyKey);
  }
}
