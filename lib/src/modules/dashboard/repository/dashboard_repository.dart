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
    final response = await _client
        .from('rides')
        .select('*, profiles!left(first_name, last_name)')
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => RideModel.fromJson(json as Map<String, dynamic>))
        .toList();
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
    String? driverId,
  }) async {
    await _client.from('rides').insert({
      'pickup_address': address.trim(),
      'driver_value': value,
      'service_type': serviceType.trim().toLowerCase(), // Standardization to lowercase
      'observations': observations?.trim(),
      'driver_id': driverId,
      'status': 'pending',
    });
  }

  /// Retrieves the list of available drivers (profiles) from the database.
  /// Returns ID and full name components.
  Future<List<Map<String, dynamic>>> fetchDrivers() async {
    final response = await _client
        .from('profiles')
        .select('id, first_name, last_name')
        .order('first_name');
    return List<Map<String, dynamic>>.from(response);
  }

  /// Assigns a specific driver to a pending ride.
  /// Updates the status to 'assigned' automatically.
  Future<void> assignDriver(String rideId, String driverId) async {
    await _client.from('rides').update({
      'driver_id': driverId,
      'status': 'assigned',
    }).eq('id', rideId);
  }
}
