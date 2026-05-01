import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/ride_model.dart';

/// Repository responsible for data operations related to the Dashboard.
/// Handles fetching, real-time subscriptions, and creating/updating rides.
class DashboardRepository {
  final SupabaseClient _client;

  DashboardRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Fetches all rides with a left join on the profiles table.
  /// Ordered by creation date (descending) to show the most recent first.
  Future<List<RideModel>> fetchRides() async {
    try {
      final response = await _client
          .from('rides')
          .select('*, profiles!left(first_name, last_name)')
          .order('created_at', ascending: false);


      final list = response as List;
      return list.map((json) {
        try {
          return RideModel.fromJson(json as Map<String, dynamic>);
        } catch (e) {
          debugPrint('Dashboard Repo: Error parsing ride: $e');
          // Return a fallback or skip (returning null and filtering is safer)
          return null;
        }
      }).whereType<RideModel>().toList();
    } catch (e) {
      debugPrint('Dashboard Repo: fetchRides failed: $e');
      rethrow;
    }
  }

  /// Subscribes to changes in the 'rides' table using Supabase Real-time.
  /// This returns a Stream that emits the entire ordered list whenever a change occurs.
  Stream<List<Map<String, dynamic>>> subscribeToRides() {
    return _client
        .from('rides')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);
  }

  /// Creates a new ride record in the database.
  /// [serviceType] is automatically trimmed and converted to lowercase to maintain 
  /// consistency (e.g., 'entrega', 'coleta', 'serviço') as per system requirements.
  Future<void> createRide({
    required String address,
    double value = 0.0,
    required String serviceType,
    String? observations,
    String? clientName,
    String? driverId,
    String status = 'pending',
    String? deliveryAddress,
    double? pickupLat,
    double? pickupLng,
  }) async {
    await _client.from('rides').insert({
      'pickup_address': address.trim(),
      'driver_value': value,
      'service_type': serviceType.trim().toLowerCase(),
      'observations': observations?.trim(),
      'driver_id': driverId,
      'status': status,
      'client_name': clientName?.trim(),
      'delivery_address': deliveryAddress?.trim(),
      'pickup_lat': pickupLat,
      'pickup_lng': pickupLng,
    });
  }

  /// Retrieves the list of available drivers (profiles) from the database.
  /// Returns ID and full name components.
  Future<List<Map<String, dynamic>>> fetchDrivers() async {
    final response = await _client
        .from('profiles')
        .select('id, first_name, last_name, is_company_driver')
        .order('first_name');
    return List<Map<String, dynamic>>.from(response);
  }

  /// Updates the driver assigned to a ride without changing its status.
  /// Used for preparing assignments in the "Despacho" tab.
  Future<void> assignDriver(String rideId, String driverId) async {
    await _client.from('rides').update({
      'driver_id': driverId,
    }).eq('id', rideId);
  }

  /// Updates the status of multiple rides at once.
  /// Used for the "Send All" functionality in the Dashboard.
  Future<void> updateMultipleRidesStatus(List<String> ids, String newStatus) async {
    await _client.from('rides').update({
      'status': newStatus,
    }).inFilter('id', ids);
  }

  /// Deletes a specific ride.
  Future<void> deleteRide(String id) async {
    await _client.from('rides').delete().eq('id', id);
  }

  /// Updates a specific ride's data.
  Future<void> updateRide(String id, Map<String, dynamic> data) async {
    await _client.from('rides').update(data).eq('id', id);
  }

  /// Updates the company status of a driver.
  Future<void> updateDriverCompanyStatus(String driverId, bool isCompany) async {
    await _client.from('profiles').update({
      'is_company_driver': isCompany,
    }).eq('id', driverId);
  }

  /// Fetches a list of recent unique pickup addresses for autocomplete.
  Future<List<String>> fetchDistinctAddresses() async {
    final response = await _client
        .from('rides')
        .select('pickup_address')
        .order('created_at', ascending: false)
        .limit(1000); // Limit to recent to avoid massive payloads
        
    final addresses = (response as List)
        .map((r) => r['pickup_address']?.toString())
        .where((a) => a != null)
        .map((a) => (a ?? '').trim())
        .where((a) => a.isNotEmpty)
        .toSet()
        .toList();
        
    // Sort alphabetically
    addresses.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return addresses;
  }
}
