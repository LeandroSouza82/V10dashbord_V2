import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Reads the Mapbox access token from the .env file loaded at boot.
class MapboxConfig {
  static String get token => dotenv.env['MAPBOX_ACCESS_TOKEN'] ?? '';
}
