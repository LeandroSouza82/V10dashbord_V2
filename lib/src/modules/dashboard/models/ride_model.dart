class RideModel {
  final String id;
  final String? driverId;
  final double driverValue;
  final String status;
  final DateTime createdAt;
  final String? pickupAddress;
  final dynamic destinationPoints;
  final bool isSuperRoute;
  final String? failureReason;
  final String? driverFirstName;
  final String? driverLastName;
  final String serviceType;
  final String? observations;
  final String? clientName;
  final String? deliveryAddress;
  final double pickupLat;
  final double pickupLng;

  const RideModel({
    required this.id,
    this.driverId,
    required this.driverValue,
    required this.status,
    required this.createdAt,
    this.pickupAddress,
    this.destinationPoints,
    this.isSuperRoute = false,
    this.failureReason,
    this.driverFirstName,
    this.driverLastName,
    this.serviceType = 'Entrega',
    this.observations,
    this.clientName,
    this.deliveryAddress,
    this.pickupLat = 0.0,
    this.pickupLng = 0.0,
  });

  factory RideModel.fromJson(Map<String, dynamic> map) {
    // Extrai dados do join com profiles de forma robusta (Map ou List)
    final profilesRaw = map['profiles'];
    final profiles = profilesRaw is Map<String, dynamic> 
        ? profilesRaw 
        : (profilesRaw is List && profilesRaw.isNotEmpty ? profilesRaw.first as Map<String, dynamic> : null);

    return RideModel(
      id: (map['id'] ?? '').toString(),
      driverId: map['driver_id']?.toString(),
      driverValue: _toDouble(map['driver_value']),
      status: (map['status'] ?? 'pending').toString(),
      createdAt: map['created_at'] != null 
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      pickupAddress: (map['pickup_address'] ?? 'Vazio').toString(),
      destinationPoints: map['destination_points'],
      isSuperRoute: map['is_super_route'] as bool? ?? false,
      failureReason: map['failure_reason']?.toString(),
      driverFirstName: profiles?['first_name']?.toString(),
      driverLastName: profiles?['last_name']?.toString(),
      serviceType: (map['service_type'] ?? 'Entrega').toString(),
      observations: map['observations']?.toString(),
      clientName: (map['client_name'] ?? map['passenger_name'])?.toString(),
      deliveryAddress: map['delivery_address']?.toString(),
      pickupLat: (map['pickup_lat'] ?? 0.0).toDouble(),
      pickupLng: (map['pickup_lng'] ?? 0.0).toDouble(),
    );
  }

  /// Converte o modelo para Map (usado no insert do Supabase).
  Map<String, dynamic> toMap() {
    return {
      if (driverId != null) 'driver_id': driverId,
      'driver_value': driverValue,
      'status': status,
      'pickup_address': pickupAddress,
      'destination_points': destinationPoints,
      'is_super_route': isSuperRoute,
      'failure_reason': failureReason,
      'service_type': serviceType,
      'observations': observations,
      'client_name': clientName,
      'delivery_address': deliveryAddress,
      'pickup_lat': pickupLat,
      'pickup_lng': pickupLng,
    };
  }

  /// Converte qualquer valor numérico para double com segurança.
  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  /// Nome completo do motorista, com fallback seguro.
  String get driverFullName {
    final first = driverFirstName ?? '';
    final last = driverLastName ?? '';
    final full = '$first $last'.trim();
    return full.isEmpty ? 'Aguardando' : full;
  }
}
