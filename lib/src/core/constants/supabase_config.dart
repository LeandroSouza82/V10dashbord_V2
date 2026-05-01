import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

class SupabaseConfig {
  static String get url {
    final u = dotenv.env['SUPABASE_URL'];
    if (u == null || u.isEmpty) {
      debugPrint('⚠️ ALERTA: SUPABASE_URL não encontrado no arquivo .env');
      return '';
    }
    return u;
  }

  static String get anonKey {
    final k = dotenv.env['SUPABASE_ANON_KEY'];
    if (k == null || k.isEmpty) {
      debugPrint('⚠️ ALERTA: SUPABASE_ANON_KEY não encontrado no arquivo .env');
      return '';
    }
    return k;
  }
}
