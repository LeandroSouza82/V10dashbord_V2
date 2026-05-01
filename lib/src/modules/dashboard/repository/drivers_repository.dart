import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository responsible for data operations related to Drivers (Profiles).
class DriversRepository {
  final SupabaseClient _client;

  DriversRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Retrieves the list of available drivers (profiles) from the database.
  Future<List<Map<String, dynamic>>> fetchDrivers() async {
    final response = await _client
        .from('profiles')
        .select('id, first_name, last_name, is_company_driver, lat, lng')
        .order('first_name');
    
    return List<Map<String, dynamic>>.from(response);
  }

  /// Updates the company status of a driver.
  Future<void> updateDriverCompanyStatus(String driverId, bool isCompany) async {
    debugPrint('Drivers Repo: Updating profiles SET is_company_driver = $isCompany WHERE id = $driverId');
    await _client.from('profiles').update({
      'is_company_driver': isCompany,
    }).eq('id', driverId);
    debugPrint('Drivers Repo: Update completed successfully.');
  }

  /// Subscribes to changes in the 'profiles' table using Supabase Real-time.
  Stream<List<Map<String, dynamic>>> subscribeToDrivers() {
    return _client
        .from('profiles')
        .stream(primaryKey: ['id'])
        .order('first_name');
  }
}
