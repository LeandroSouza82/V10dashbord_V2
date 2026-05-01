import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/mapbox_config.dart';

class MapboxService {
  static final String _token = MapboxConfig.token;

  /// Converte um endereço em coordenadas (Lat/Lng).
  static Future<Map<String, double>?> geocode(String address) async {
    if (address.isEmpty || _token.isEmpty) return null;

    // 1. Normalização de Query: Remove complementos que confundem o GPS
    String refined = address.trim();
    
    // Remove complementos comuns
    final complements = ['apartamento', 'apto', 'sala', 'salao', 'fundos', 'casa', 'bloco', 'anexo'];
    for (var comp in complements) {
      refined = refined.replaceFirst(RegExp(',?\\s*$comp\\s*\\d*', caseSensitive: false), '');
    }

    // Corrige erros comuns de digitação/abreviação
    if (refined.toLowerCase().startsWith('nida')) {
      refined = refined.replaceFirst(RegExp('nida', caseSensitive: false), 'Avenida');
    }

    // Caso o endereço seja da "Central", retornamos as coordenadas fixas
    if (refined.toLowerCase().contains('central') || refined.toLowerCase().contains('sede')) {
      final centralCoords = {'lat': -27.6433, 'lng': -48.6655};
      print('>>> [GEO] Usando coordenadas fixas da Central: $centralCoords');
      return centralCoords;
    }

    // Anexa contexto regional para aumentar a precisão
    final lowerRefined = refined.toLowerCase();
    if (!lowerRefined.contains('palhoça') && !lowerRefined.contains('sc') && !lowerRefined.contains('brasil')) {
      refined += ', Palhoça - SC, Brasil';
    }

    return await _performGeocode(refined, address);
  }

  static Future<Map<String, double>?> _performGeocode(String refined, String original) async {
    print('>>> [GEO] Tentando localizar: $refined');

    try {
      // 2. Parâmetros de API: country=BR e proximity mantidos para focar na região
      const String proximity = '-48.54,-27.59'; 
      
      final url = 'https://api.mapbox.com/geocoding/v5/mapbox.places/${Uri.encodeComponent(refined)}.json?'
          'access_token=$_token'
          '&limit=1'
          '&proximity=$proximity'
          '&country=BR'
          '&language=pt';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List features = data['features'] ?? [];
        
        if (features.isNotEmpty) {
          final feature = features[0];
          final center = feature['center'];
          
          final coordinates = {
            'lng': (center[0] as num).toDouble(),
            'lat': (center[1] as num).toDouble(),
          };
          
          print('>>> [GEO] Coordenadas encontradas: ${coordinates['lat']}, ${coordinates['lng']}');
          return coordinates;
        } else {
          // 3. Fallback Inteligente: Tenta 'Rua, Número, Cidade'
          if (refined.contains(',')) {
            final parts = refined.split(',').map((e) => e.trim()).toList();
            
            // Caso tenhamos Rua, Número, Bairro, Cidade, Estado, Brasil (>= 4 partes)
            if (parts.length >= 4) {
              // Pegamos Rua (0), Número (1) e Cidade (provavelmente 3 se o bairro estiver em 2)
              // Mas para ser mais seguro, vamos tentar remover o bairro e o país
              final street = parts[0];
              final number = parts[1];
              final city = parts.length > 3 ? parts[3] : parts.last;
              
              final fallback = '$street, $number, $city';
              if (fallback != refined) {
                print('>>> [GEO] Zero resultados. Tentando fallback (Rua, Nº, Cidade): $fallback');
                return await _performGeocode(fallback, original);
              }
            } else if (parts.length > 1) {
              // Fallback extremo: apenas a primeira e a última parte
              final fallback = '${parts.first}, ${parts.last}'.trim();
              if (fallback != refined) {
                print('>>> [GEO] Zero resultados. Tentando fallback simplificado: $fallback');
                return await _performGeocode(fallback, original);
              }
            }
          }
          
          print('>>> [GEO] Resultado: Nenhum feature encontrado para "$refined"');
          throw Exception('Não encontramos o ponto exato. Verifique o número da casa ou tente uma rua próxima.');
        }
      } else {
        throw Exception('Erro na comunicação com o serviço de mapas (Status: ${response.statusCode})');
      }
    } catch (e) {
      print('>>> [GEO] ERRO: $e');
      rethrow;
    }
  }
}
