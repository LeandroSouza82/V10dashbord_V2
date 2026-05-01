import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

class MapboxConfig {
  static String get token {
    final t = dotenv.env['MAPBOX_TOKEN'];
    if (t == null || t.isEmpty) {
      debugPrint('⚠️ ALERTA: MAPBOX_TOKEN não encontrado no arquivo .env');
      return '';
    }
    return t;
  }
}
