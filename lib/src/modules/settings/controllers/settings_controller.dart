import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsController extends ChangeNotifier {
  bool _useBaseLocation = false;
  String _baseAddress = '';
  double? _baseLat;
  double? _baseLng;

  bool get useBaseLocation => _useBaseLocation;
  String get baseAddress => _baseAddress;
  double? get baseLat => _baseLat;
  double? get baseLng => _baseLng;

  SettingsController() {
    loadSettings();
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _useBaseLocation = prefs.getBool('useBaseLocation') ?? false;
    _baseAddress = prefs.getString('baseAddress') ?? '';
    _baseLat = prefs.getDouble('baseLat');
    _baseLng = prefs.getDouble('baseLng');
    notifyListeners();
  }

  Future<void> updateHubMode(bool value) async {
    _useBaseLocation = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('useBaseLocation', value);
    notifyListeners();
  }

  Future<void> updateBaseAddress(String address, {double? lat, double? lng}) async {
    _baseAddress = address;
    _baseLat = lat;
    _baseLng = lng;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('baseAddress', address);
    if (lat != null) await prefs.setDouble('baseLat', lat);
    if (lng != null) await prefs.setDouble('baseLng', lng);
    
    notifyListeners();
  }
}
