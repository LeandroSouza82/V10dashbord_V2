import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/ride_model.dart';
import '../../../core/services/mapbox_service.dart';

/// Repository responsible for data operations related to Rides.
/// Handles fetching, real-time subscriptions, and creating/updating rides.
class RidesRepository {
  final SupabaseClient _client;

  RidesRepository({SupabaseClient? client})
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
          debugPrint('Rides Repo: Error parsing ride: $e');
          return null;
        }
      }).whereType<RideModel>().toList();
    } catch (e) {
      debugPrint('Rides Repo: fetchRides failed: $e');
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
  /// Geocodes the [deliveryAddress] via Mapbox and injects `destination_points`
  /// as JSONB: `[{"lat": value, "lng": value}]`.
  Future<void> createRide({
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
    List<Map<String, dynamic>>? destinationPoints;

    if (deliveryAddress != null && deliveryAddress.trim().isNotEmpty) {
      try {
        final destinationCoords = await MapboxService.geocode(deliveryAddress);
        if (destinationCoords != null) {
          final double? lat = destinationCoords['lat'];
          final double? lng = destinationCoords['lng'];
          if (lat != null && lng != null) {
            destinationPoints = <Map<String, dynamic>>[
              <String, dynamic>{'lat': lat, 'lng': lng},
            ];
          }
        }
      } catch (e) {
        debugPrint('Rides Repo: Failed to geocode delivery address on create: $e');
      }
    }

    // Sanitiza driver_id: string vazia vira null para não quebrar FK (UUID)
    final sanitizedDriverId = (driverId != null && driverId.trim().isNotEmpty) ? driverId.trim() : null;

    final payload = <String, dynamic>{
      'pickup_address': address.trim(),
      'driver_value': value.toDouble(),
      'service_type': serviceType.trim(),
      'observations': observations?.trim(),
      'driver_id': sanitizedDriverId,
      'status': status,
      'client_name': clientName?.trim(),
      'delivery_address': deliveryAddress?.trim(),
      'pickup_lat': pickupLat,
      'pickup_lng': pickupLng,
      'destination_points': destinationPoints,
      'is_super_route': false,
      'is_frotista': false,
    };

    // Força a conversão para evitar Erro 400 de tipagem e case-sensitive
    payload['service_type'] = payload['service_type']?.toString().toLowerCase();
    payload['status'] = payload['status']?.toString().toLowerCase();
    payload['driver_value'] = double.tryParse(payload['driver_value'].toString()) ?? 0.0;
    payload['is_super_route'] = payload['is_super_route'] ?? false;
    payload['is_frotista'] = payload['is_frotista'] ?? false;

    debugPrint('🚨 [PAYLOAD HIGIENIZADO]: $payload');

    try {
      await _client.from('rides').insert(payload);
    } catch (e) {
      debugPrint('🚨 ERRO FATAL SUPABASE: $e');
      rethrow;
    }
  }

  /// Updates the driver assigned to a ride without changing its status.
  /// Used for preparing assignments in the "Despacho" tab.
  Future<void> assignDriver(String rideId, String driverId) async {
    final payload = <String, dynamic>{
      'driver_id': driverId,
    };
    payload['service_type'] = payload['service_type']?.toString().toLowerCase();
    payload['status'] = payload['status']?.toString().toLowerCase();
    payload.removeWhere((k, v) => v == null && (k == 'service_type' || k == 'status'));

    await _client.from('rides').update(payload).eq('id', rideId);
  }

  /// Updates the status of multiple rides at once.
  /// Used for the "Send All" functionality in the Dashboard.
  Future<void> updateMultipleRidesStatus(List<String> ids, String newStatus) async {
    final payload = <String, dynamic>{
      'status': newStatus,
    };
    payload['service_type'] = payload['service_type']?.toString().toLowerCase();
    payload['status'] = payload['status']?.toString().toLowerCase();
    payload.removeWhere((k, v) => v == null && (k == 'service_type' || k == 'status'));

    await _client.from('rides').update(payload).inFilter('id', ids);
  }

  /// Deletes a specific ride.
  Future<void> deleteRide(String id) async {
    await _client.from('rides').delete().eq('id', id);
  }

  /// Updates a specific ride's data.
  /// Re-geocodes the delivery address if it changed to keep `destination_points` in sync.
  Future<void> updateRide(String id, Map<String, dynamic> data) async {
    final payload = Map<String, dynamic>.from(data);
    if (payload.containsKey('delivery_address')) {
      final String? deliveryAddress = payload['delivery_address'] as String?;
      if (deliveryAddress != null && deliveryAddress.trim().isNotEmpty) {
        try {
          final destinationCoords = await MapboxService.geocode(deliveryAddress);
          if (destinationCoords != null) {
            final double? lat = destinationCoords['lat'];
            final double? lng = destinationCoords['lng'];
            if (lat != null && lng != null) {
              payload['destination_points'] = <Map<String, dynamic>>[
                <String, dynamic>{'lat': lat, 'lng': lng},
              ];
            }
          }
        } catch (e) {
          debugPrint('Rides Repo: Failed to geocode delivery address on update: $e');
        }
      } else {
        payload['destination_points'] = null;
      }
    }

    payload['service_type'] = payload['service_type']?.toString().toLowerCase();
    payload['status'] = payload['status']?.toString().toLowerCase();
    payload.removeWhere((k, v) => v == null && (k == 'service_type' || k == 'status') && !data.containsKey(k));

    await _client.from('rides').update(payload).eq('id', id);
  }

  /// Fetches a list of recent unique pickup addresses for autocomplete.
  Future<List<String>> fetchDistinctAddresses() async {
    final response = await _client
        .from('rides')
        .select('pickup_address')
        .order('created_at', ascending: false)
        .limit(1000);
        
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

  // ─── Logistics Config ───

  /// Fetches the global logistics configuration (Hub settings).
  Future<Map<String, dynamic>?> fetchLogisticsConfig() async {
    try {
      final response = await _client
          .from('logistics_config')
          .select()
          .maybeSingle();
      return response;
    } catch (e) {
      debugPrint('Rides Repo: fetchLogisticsConfig failed: $e');
      return null;
    }
  }

  /// Updates the global logistics configuration.
  Future<void> updateLogisticsConfig(Map<String, dynamic> data) async {
    try {
      await _client.from('logistics_config').upsert({
        'id': 1,
        ...data,
      });
    } catch (e) {
      debugPrint('Rides Repo: updateLogisticsConfig failed: $e');
      rethrow;
    }
  }
}
