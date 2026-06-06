import 'dart:math' as math;

class PricingService {
  static const double baseMinimum = 7.00;
  static const double pricePerKm = 2.50;
  static const double pricePerMin = 0.30;
  static const double platformMargin = 1.20; // 20% margem

  /// Calcula o valor sugerido para a corrida com base na distância (km) e duração (minutos).
  static double calculateFairPrice(double kms, int minutes) {
    final double rawValue = (baseMinimum + (kms * pricePerKm) + (minutes * pricePerMin)) * platformMargin;
    return math.max(baseMinimum, double.parse(rawValue.toStringAsFixed(2)));
  }
}
