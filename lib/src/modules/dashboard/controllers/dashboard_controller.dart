import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/ride_model.dart';
import '../repository/dashboard_repository.dart';

/// Controller that manages the state of the Dashboard.
/// Uses [ChangeNotifier] to notify the UI about updates.
class DashboardController extends ChangeNotifier {
  final DashboardRepository _repository;

  DashboardController({DashboardRepository? repository})
      : _repository = repository ?? DashboardRepository();

  List<RideModel> _rides = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  StreamSubscription? _ridesSubscription;

  // ─── State Getters ───

  /// Returns the list of rides, applying an in-memory filter if [searchQuery] is present.
  /// The filtering is case-insensitive and checks both the pickup address and the driver's name.
  List<RideModel> get rides {
    if (_searchQuery.isEmpty) return _rides;
    final q = _searchQuery.toLowerCase();
    return _rides.where((r) {
      final address = (r.pickupAddress ?? '').toLowerCase();
      final driver = r.driverFullName.toLowerCase();
      return address.contains(q) || driver.contains(q);
    }).toList();
  }

  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;

  // ─── Search Logic ───

  /// Updates the current search query and triggers a UI update.
  void updateSearchQuery(String query) {
    _searchQuery = query;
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
      _rides.where((r) => r.status == 'pending').toList();

  // ─── Real-Time Integration ───

  /// Initializes the real-time subscription to the 'rides' table.
  /// Updates the local [_rides] list automatically whenever changes occur in the database.
  void startListeningRides() {
    _isLoading = true;
    _error = null;
    notifyListeners();

    _ridesSubscription?.cancel();
    _ridesSubscription = _repository.subscribeToRides().listen(
      (data) {
        _rides = data.map((json) => RideModel.fromJson(json)).toList();
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Erro no Real-time: $e';
        _isLoading = false;
        notifyListeners();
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
    String? driverId,
  }) async {
    try {
      await _repository.createRide(
        address: address,
        value: value,
        serviceType: serviceType,
        observations: observations,
        driverId: driverId,
      );
      return true;
    } catch (e) {
      debugPrint('Error creating ride: $e');
      return false;
    }
  }

  /// Fetches the list of available drivers for assignment.
  Future<List<Map<String, dynamic>>> fetchDrivers() async {
    return _repository.fetchDrivers();
  }

  /// Assigns a driver to a specific ride.
  /// Returns [true] on success.
  Future<bool> assignDriver(String rideId, String driverId) async {
    try {
      await _repository.assignDriver(rideId, driverId);
      return true;
    } catch (e) {
      debugPrint('Error assigning driver: $e');
      return false;
    }
  }

  @override
  void dispose() {
    _ridesSubscription?.cancel();
    super.dispose();
  }
}
