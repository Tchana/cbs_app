/// Supabase configuration.
/// Project URL and publishable key from Supabase Dashboard → Project Settings → API.
class SupabaseConfig {
  SupabaseConfig._();

  // The defaults are the online project. A test build can point at the local copy
  // with --dart-define (see scripts/run_local.ps1).
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://iylfaoatiywgkdonokuk.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'sb_publishable_0XpHADmXsYlAdy339_5K0g_1nR_wJPJ',
  );
}
