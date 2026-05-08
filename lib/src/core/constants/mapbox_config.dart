import 'package:flutter_dotenv/flutter_dotenv.dart';

class MapboxConfig {
  static String get token {
    return dotenv.env['MAPBOX_ACCESS_TOKEN'] ?? '';
  }
}
