import 'package:flutter/material.dart';
import '../../dashboard/repository/rides_repository.dart';

class SettingsController extends ChangeNotifier {
  final RidesRepository _repository = RidesRepository();
  
  bool _useBaseLocation = true; // Default to true as per user preference for 'Empresa/Central'
  String _baseAddress = '';
  double? _baseLat;
  double? _baseLng;
  bool _isLoaded = false;

  bool get useBaseLocation => _useBaseLocation;
  String get baseAddress => _baseAddress;
  double? get baseLat => _baseLat;
  double? get baseLng => _baseLng;
  bool get isLoaded => _isLoaded;

  SettingsController() {
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      final config = await _repository.fetchLogisticsConfig();
      
      if (config != null) {
        _useBaseLocation = config['use_base_location'] as bool? ?? true;
        _baseAddress = config['base_address']?.toString() ?? '';
        _baseLat = (config['base_lat'] as num?)?.toDouble();
        _baseLng = (config['base_lng'] as num?)?.toDouble();
        _isLoaded = true;
        
        debugPrint('>>> [DB] Configuração de Hub carregada: $_baseAddress | Ativo: $_useBaseLocation');
      }
      notifyListeners();
    } catch (e) {
      debugPrint('SettingsController: Error loading settings: $e');
    }
  }

  Future<void> updateHubMode(bool value) async {
    _useBaseLocation = value;
    notifyListeners();
    
    try {
      await _repository.updateLogisticsConfig({
        'use_base_location': value,
      });
    } catch (e) {
      debugPrint('SettingsController: Error updating hub mode: $e');
    }
  }

  Future<void> updateBaseAddress(String address, {double? lat, double? lng}) async {
    _baseAddress = address;
    _baseLat = lat;
    _baseLng = lng;
    notifyListeners();
    
    try {
      await _repository.updateLogisticsConfig({
        'base_address': address,
        'base_lat': lat,
        'base_lng': lng,
      });
      debugPrint('>>> [DB] Endereço da Central atualizado: $address');
    } catch (e) {
      debugPrint('SettingsController: Error updating base address: $e');
    }
  }
}
