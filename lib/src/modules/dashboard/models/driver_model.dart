class DriverModel {
  final String id;
  final String firstName;
  final String lastName;
  final bool isCompanyDriver;
  final double? lat;
  final double? lng;

  DriverModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.isCompanyDriver,
    this.lat,
    this.lng,
  });

  factory DriverModel.fromMap(Map<String, dynamic> map) {
    return DriverModel(
      id: map['id']?.toString() ?? '',
      firstName: map['first_name']?.toString() ?? '',
      lastName: map['last_name']?.toString() ?? '',
      // Mapeamento cirúrgico: Nulo ou True vira 'Empresa' (True) conforme pedido
      isCompanyDriver: map['is_company_driver'] != false,
      lat: map['lat'] != null ? (map['lat'] as num).toDouble() : null,
      lng: map['lng'] != null ? (map['lng'] as num).toDouble() : null,
    );
  }

  String get fullName => '$firstName $lastName'.trim();
}
