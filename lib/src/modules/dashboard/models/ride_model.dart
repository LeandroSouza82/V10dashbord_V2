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

  factory RideModel.fromJson(Map<String, dynamic> json) {
    // Extrai dados do join com profiles de forma robusta (Map ou List)
    final profilesRaw = json['profiles'];
    final profiles = profilesRaw is Map<String, dynamic> 
        ? profilesRaw 
        : (profilesRaw is List && profilesRaw.isNotEmpty ? profilesRaw.first as Map<String, dynamic> : null);

    return RideModel(
      id: (json['id'] ?? '').toString(),
      driverId: json['driver_id']?.toString(),
      driverValue: _toDouble(json['driver_value']),
      status: (json['status'] ?? 'pending').toString(),
      createdAt: json['created_at'] != null 
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      pickupAddress: (json['pickup_address'] ?? 'Endereço não informado').toString(),
      destinationPoints: json['destination_points'],
      isSuperRoute: json['is_super_route'] as bool? ?? false,
      failureReason: json['failure_reason']?.toString(),
      driverFirstName: profiles?['first_name']?.toString(),
      driverLastName: profiles?['last_name']?.toString(),
      serviceType: (json['service_type'] ?? 'Entrega').toString(),
      observations: json['observations']?.toString(),
      clientName: (json['client_name'] ?? json['passenger_name'])?.toString(),
      deliveryAddress: json['delivery_address']?.toString(),
      pickupLat: _toDouble(json['pickup_lat']),
      pickupLng: _toDouble(json['pickup_lng']),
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
