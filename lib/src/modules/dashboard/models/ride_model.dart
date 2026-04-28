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
  });

  factory RideModel.fromJson(Map<String, dynamic> json) {
    // Extrai dados do join com profiles (pode ser Map ou null)
    final profiles = json['profiles'] as Map<String, dynamic>?;

    return RideModel(
      id: json['id'] as String,
      driverId: json['driver_id'] as String?,
      driverValue: _toDouble(json['driver_value']),
      status: json['status'] as String? ?? 'unknown',
      createdAt: DateTime.parse(json['created_at'] as String),
      pickupAddress: json['pickup_address'] as String?,
      destinationPoints: json['destination_points'],
      isSuperRoute: json['is_super_route'] as bool? ?? false,
      failureReason: json['failure_reason'] as String?,
      driverFirstName: profiles?['first_name'] as String?,
      driverLastName: profiles?['last_name'] as String?,
      serviceType: json['service_type'] as String? ?? 'Entrega',
      observations: json['observations'] as String?,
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
    return full.isEmpty ? 'Sem motorista' : full;
  }
}
