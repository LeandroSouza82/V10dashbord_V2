import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../constants/mapbox_config.dart';

class MapboxService {
  static final String _token = MapboxConfig.token;

  /// Converte um endereço em coordenadas (Lat/Lng).
  static Future<Map<String, double>?> geocode(String address) async {
    if (address.isEmpty || _token.isEmpty) return null;

    // 1. Refinamento Inteligente: Garante contexto regional se não presente
    String fullQuery = address.trim();
    final lowerQuery = fullQuery.toLowerCase();
    if (!lowerQuery.endsWith('sc') && !lowerQuery.endsWith('santa catarina') && !lowerQuery.contains('santa catarina, brasil')) {
      fullQuery += ', Santa Catarina, Brasil';
    }

    try {
      // 2. Parâmetros de API: BBox (Grande Floripa), Proximidade, Idioma e País
      const String bbox = '-48.85,-27.90,-48.30,-27.25';
      const String proximity = '-48.54,-27.59'; 
      
      final url = 'https://api.mapbox.com/geocoding/v5/mapbox.places/${Uri.encodeComponent(fullQuery)}.json?'
          'access_token=$_token'
          '&limit=1'
          '&bbox=$bbox'
          '&proximity=$proximity'
          '&country=BR'
          '&language=pt';

      // 3. Log para Teste Manual
      debugPrint('>>> [GEOCODING] Query: $fullQuery');
      debugPrint('>>> [GEOCODING] URL: $url');

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List features = data['features'] ?? [];
        
        if (features.isNotEmpty) {
          final feature = features[0];
          final center = feature['center'];
          // Mapbox retorna [lng, lat]
          return {
            'lng': (center[0] as num).toDouble(),
            'lat': (center[1] as num).toDouble(),
          };
        } else {
          // 4. Validação de Filtro: Lança exceção se fora da área de cobertura
          throw Exception('Endereço fora da área de cobertura (Grande Florianópolis)');
        }
      } else {
        throw Exception('Erro na comunicação com o serviço de mapas (Status: ${response.statusCode})');
      }
    } catch (e) {
      debugPrint('>>> [GEOCODING] ERRO: $e');
      rethrow; // Repassa a exceção para ser capturada pela UI
    }
  }
}
