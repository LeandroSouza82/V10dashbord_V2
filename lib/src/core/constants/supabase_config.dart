import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Reads Supabase credentials from the .env file loaded at boot via flutter_dotenv.
/// Never falls back to compile-time constants to avoid silent misconfigurations.
class SupabaseConfig {
  static String get url => dotenv.env['SUPABASE_URL'] ?? '';
  static String get anonKey => dotenv.env['SUPABASE_ANON_KEY'] ?? '';
}
