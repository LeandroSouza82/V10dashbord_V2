import 'dart:async';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ride_model.dart';
import '../models/driver_model.dart';
import '../repository/rides_repository.dart';
import '../repository/drivers_repository.dart';
import '../../../core/constants/supabase_config.dart';

class DashboardController extends ChangeNotifier {
  final RidesRepository _ridesRepository;
  final DriversRepository _driversRepository;

  DashboardController({
    RidesRepository? ridesRepository,
    DriversRepository? driversRepository,
  })  : _ridesRepository = ridesRepository ?? RidesRepository(),
        _driversRepository = driversRepository ?? DriversRepository();

  List<RideModel> _rides = [];
  List<DriverModel> _drivers = [];
  List<String> _addresses = [];
  bool _isLoading = false;
  bool _isLoadingDrivers = false;
  bool _isLoadingAddresses = false;
  bool _hasLoggedRealtimeError = false;
  String? _error;
  String _searchQuery = '';
  String? _selectedDriverId;
  bool keepFrotaPropriaActive = false;
  
  // Variáveis para captura de nova corrida (solicitado pelo usuário)
  final pickupAddressController = TextEditingController();
  final pickupAddress = ValueNotifier<String>('');
  final pickupLat = ValueNotifier<double>(0.0);
  final pickupLng = ValueNotifier<double>(0.0);

  // Stream para notificar o mapa que ele deve se mover
  final _mapMoveController = StreamController<LatLng>.broadcast();
  Stream<LatLng> get mapMoveStream => _mapMoveController.stream;

  StreamSubscription? _ridesSubscription;
  StreamSubscription? _driversSubscription;
  static const _kDriverKey = 'v10_selected_driver_id';

  // ─── State Getters ───

  /// Returns the list of rides, applying an in-memory filter if [searchQuery] is present.
  /// The filtering is case-insensitive and checks both the pickup address and the driver's name.
  List<RideModel> get rides {
    List<RideModel> list = _rides;
    
    // Filter by selected driver if applicable
    if (_selectedDriverId != null) {
      list = list.where((r) => r.driverId == _selectedDriverId).toList();
    }

    if (_searchQuery.isEmpty) return list;
    
    final q = _searchQuery.toLowerCase();
    return list.where((r) {
      final address = (r.pickupAddress ?? '').toLowerCase();
      final driver = r.driverFullName.toLowerCase();
      return address.contains(q) || driver.contains(q);
    }).toList();
  }

  bool get isLoading => _isLoading;
  bool get isLoadingDrivers => _isLoadingDrivers;
  bool get isLoadingAddresses => _isLoadingAddresses;
  List<DriverModel> get drivers => _drivers;
  List<String> get addresses => _addresses;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String? get selectedDriverId => _selectedDriverId;
  
  // Getters para captura
  String get currentPickupAddress => pickupAddressController.text;
  double get currentPickupLat => pickupLat.value;
  double get currentPickupLng => pickupLng.value;
  
  /// Returns the actual driver object if one is selected.
  DriverModel? get selectedDriver {
    if (_selectedDriverId == null) return null;
    try {
      return _drivers.firstWhere((d) => d.id == _selectedDriverId);
    } catch (_) {
      return null;
    }
  }

  // ─── Search Logic ───

  // ─── Filter Logic ───
  
  /// Updates the driver filter and persists it.
  Future<void> updateSelectedDriver(String? driverId) async {
    _selectedDriverId = driverId;
    notifyListeners();
    
    final prefs = await SharedPreferences.getInstance();
    if (driverId == null) {
      await prefs.remove(_kDriverKey);
    } else {
      await prefs.setString(_kDriverKey, driverId);
    }
  }

  /// Clears both search and driver filter.
  void clearFilters() {
    _searchQuery = '';
    updateSelectedDriver(null);
  }

  /// Updates the current search query and triggers a UI update.
  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  /// Internal: Loads the persisted driver from cache.
  Future<void> _loadPersistedDriver() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_kDriverKey);
      if (id != null) {
        _selectedDriverId = id;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading persisted driver: $e');
    }
  }

  // Setters para captura explícita
  void setPickupData(String address, double lat, double lng, {bool moveMap = false}) {
    pickupAddressController.text = address;
    pickupAddress.value = address;
    pickupLat.value = lat;
    pickupLng.value = lng;
    
    if (moveMap && lat != 0 && lng != 0) {
      _mapMoveController.add(LatLng(lat, lng));
    }
    
    notifyListeners();
  }

  void clearPickupData() {
    pickupAddressController.clear();
    pickupAddress.value = '';
    pickupLat.value = 0.0;
    pickupLng.value = 0.0;
    notifyListeners();

  }

  // ─── KPIs (Key Performance Indicators) ───

  /// Total number of rides currently loaded in memory.
  int get totalRides => _rides.length;

  /// Count of rides with 'completed' status.
  int get completedRides =>
      _rides.where((r) => r.status == 'completed').length;

  /// Count of rides that have a failure reason recorded.
  int get failedRides =>
      _rides.where((r) => r.failureReason != null).length;

  /// Count of rides still in 'pending' status.
  int get pendingRides =>
      _rides.where((r) => r.status == 'pending').length;

  /// Returns a filtered list containing only rides with 'pending' status.
  /// Useful for the "Despacho" (Dispatch) tab.
  List<RideModel> get pendingRidesList =>
      _rides.where((r) => r.status != 'completed' && r.failureReason == null).toList();

  // ─── Real-Time Integration ───

  /// Initializes the real-time subscription to both 'rides' and 'profiles' tables.
  Future<void> startListening() async {
    await startListeningRides();
    await startListeningDrivers();
  }

  /// Initializes the real-time subscription to the 'rides' table.
  Future<void> startListeningRides() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      debugPrint('Dashboard: Iniciando busca de corridas...');
      // 1. Initial fetch to populate UI immediately with joined data
      _rides = await _ridesRepository.fetchRides().timeout(const Duration(seconds: 15));
      debugPrint('Sucesso ao carregar ${_rides.length} pinos no mapa.');
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Dashboard Error (fetchRides): $e');
      _error = 'Erro ao carregar corridas: $e';
      _isLoading = false;
      notifyListeners();
      // Even if fetch fails, we try to subscribe for future updates
    }

    // 2. Subscribe to changes for real-time updates
    if (SupabaseConfig.anonKey.isEmpty || SupabaseConfig.url.isEmpty) {
      debugPrint('Dashboard: Assinatura Realtime cancelada (Config ausente)');
      return;
    }
    void subscribeWithRetry([int attempt = 1]) {
      _ridesSubscription?.cancel();
      _ridesSubscription = _ridesRepository.subscribeToRides().listen(
        (data) {
          try {
            _rides = data.map((json) {
              try {
                return RideModel.fromJson(json);
              } catch (e) {
                debugPrint('Error parsing individual ride: $e');
                return null;
              }
            }).whereType<RideModel>().toList();
            _error = null;
            notifyListeners();
          } catch (e) {
            // Error processing updates
          }
        },
        onError: (e) {
          final errorStr = e.toString();
          if (errorStr.contains('RealtimeSubscribeException')) {
            if (!_hasLoggedRealtimeError) {
              _hasLoggedRealtimeError = true;
            }
            if (attempt < 3) {
              Future.delayed(const Duration(seconds: 15), () {
                subscribeWithRetry(attempt + 1);
              });
            }
          } else {
            _error = 'Erro na conexão em tempo real: $e';
          }
          _isLoading = false;
          notifyListeners();
        },
      );
    }
    
    subscribeWithRetry();
    
    // 3. Load persisted settings
    _loadPersistedDriver();
  }

  /// Initializes the real-time subscription to the 'profiles' (drivers) table.
  Future<void> startListeningDrivers() async {
    _isLoadingDrivers = true;
    notifyListeners();

    try {
      // 1. Initial fetch
      final rawData = await _driversRepository.fetchDrivers().timeout(const Duration(seconds: 10));
      _drivers = rawData.map((json) => DriverModel.fromMap(json)).toList();
      _isLoadingDrivers = false;
      notifyListeners();
    } catch (e) {
      _isLoadingDrivers = false;
      notifyListeners();
    }

    // 2. Real-time subscription
    if (SupabaseConfig.anonKey.isEmpty || SupabaseConfig.url.isEmpty) {
      return;
    }
    _driversSubscription?.cancel();
    _driversSubscription = _driversRepository.subscribeToDrivers().listen(
      (data) {
        _drivers = data.map((json) => DriverModel.fromMap(json)).toList();
        notifyListeners();
      },
      onError: (e) {
        final errorStr = e.toString();
        if (errorStr.contains('RealtimeSubscribeException')) {
          if (!_hasLoggedRealtimeError) {
             _hasLoggedRealtimeError = true;
          }
        }
      },
    );
  }

  // ─── Ride Operations ───

  /// Creates a new ride by delegating to the repository.
  /// Returns [true] if successful, [false] otherwise.
  Future<bool> createRide({
    required String address,
    double value = 0.0,
    required String serviceType,
    String? observations,
    String? clientName,
    String? driverId,
    String status = 'searching',
    String? deliveryAddress,
    double? pickupLat,
    double? pickupLng,
  }) async {
    try {
      await _ridesRepository.createRide(
        address: address,
        value: value,
        serviceType: serviceType,
        observations: observations,
        clientName: clientName,
        driverId: driverId,
        status: status,
        deliveryAddress: deliveryAddress,
        pickupLat: pickupLat,
        pickupLng: pickupLng,
      );
      
      // Auto-add new address to cache if not present
      final trimmedAddress = address.trim();
      if (trimmedAddress.isNotEmpty && !_addresses.contains(trimmedAddress)) {
        _addresses.add(trimmedAddress);
        _addresses.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        notifyListeners();
      }
      
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Fetches the list of available drivers for assignment.
  Future<List<DriverModel>> fetchDrivers() async {
    _isLoadingDrivers = true;
    notifyListeners();
    try {
      final rawData = await _driversRepository.fetchDrivers().timeout(const Duration(seconds: 10));
      
      _drivers = rawData.map((json) => DriverModel.fromMap(json)).toList();

      _isLoadingDrivers = false;
      notifyListeners();
      return _drivers;
    } catch (e) {
      _isLoadingDrivers = false;
      notifyListeners();
      return [];
    }
  }

  /// Fetches the list of distinct addresses for autocomplete.
  Future<List<String>> fetchAddresses() async {
    if (_addresses.isNotEmpty) return _addresses;
    
    _isLoadingAddresses = true;
    notifyListeners();
    try {
      _addresses = await _ridesRepository.fetchDistinctAddresses().timeout(const Duration(seconds: 10));
      _isLoadingAddresses = false;
      notifyListeners();
      return _addresses;
    } catch (e) {
      _isLoadingAddresses = false;
      notifyListeners();
      return [];
    }
  }

  /// Assigns a driver to a specific ride.
  /// Returns [true] on success.
  Future<bool> assignDriver(String rideId, String driverId) async {
    try {
      await _ridesRepository.assignDriver(rideId, driverId);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Sends all pending rides in the dispatch list.
  /// - Rides with an assigned driver are set to 'assigned'.
  /// - Rides without a driver are set to 'searching'.
  Future<bool> sendAllRides() async {
    final pending = pendingRidesList;
    if (pending.isEmpty) return false;

    final assignedIds = pending.where((r) => r.driverId != null).map((r) => r.id).toList();
    final searchingIds = pending.where((r) => r.driverId == null).map((r) => r.id).toList();

    try {
      if (assignedIds.isNotEmpty) {
        await _ridesRepository.updateMultipleRidesStatus(assignedIds, 'assigned');
      }
      if (searchingIds.isNotEmpty) {
        await _ridesRepository.updateMultipleRidesStatus(searchingIds, 'searching');
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Toggles the company status of a driver.
  Future<bool> toggleDriverCompanyStatus(String driverId, bool isCompany) async {
    try {
      await _driversRepository.updateDriverCompanyStatus(driverId, isCompany);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Deletes a specific ride record.
  Future<bool> deleteRide(String id) async {
    try {
      await _ridesRepository.deleteRide(id);
      return true;
    } catch (e) {
      debugPrint('Error deleting ride: $e');
      return false;
    }
  }

  /// Updates a specific ride's data.
  Future<bool> updateRide(String id, Map<String, dynamic> data) async {
    try {
      await _ridesRepository.updateRide(id, data);
      return true;
    } catch (e) {
      debugPrint('Error updating ride: $e');
      return false;
    }
  }

  /// Generates and opens a WhatsApp report with all pending rides.
  Future<void> sendWhatsAppReport() async {
    final pending = pendingRidesList;
    if (pending.isEmpty) return;

    String message = '*📋 RELATÓRIO DE DESPACHO V10*\n';
    message += 'Data: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}\n\n';

    for (final r in pending) {
      message += '*📍 Nova Corrida*\n';
      message += '👤 *Cliente:* ${r.clientName ?? 'Não informado'}\n';
      message += '🏠 *Endereço:* ${r.pickupAddress ?? 'Não informado'}\n';
      message += '📝 *Obs:* ${r.observations ?? 'Sem observação'}\n';
      message += '------------------\n';
    }

    final encodedMessage = Uri.encodeComponent(message);
    final url = Uri.parse('https://wa.me/?text=$encodedMessage');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _ridesSubscription?.cancel();
    _driversSubscription?.cancel();
    _mapMoveController.close();
    pickupAddressController.dispose();
    super.dispose();
  }
}
