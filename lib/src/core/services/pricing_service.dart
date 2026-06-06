import 'dart:math' as math;

class PricingService {
  // Parâmetros de precificação ajustáveis (modulares)
  static double pricePerKm = 1.30;
  static double pricePerMin = 0.25;
  static double absoluteMinimum = 7.00;
  static double platformCut = 0.20; // 20% retido pela plataforma

  /// Calcula o valor sugerido (finalPrice) para a corrida com base na distância (km) e duração (minutos).
  static double calculateFairPrice(double kms, int minutes) {
    final double bruto = (kms * pricePerKm) + (minutes * pricePerMin);
    final double finalPrice = math.max(absoluteMinimum, bruto);
    return double.parse(finalPrice.toStringAsFixed(2));
  }

  /// Calcula a comissão retida pela plataforma com base no valor final.
  static double calculatePlatformCut(double finalPrice) {
    return double.parse((finalPrice * platformCut).toStringAsFixed(2));
  }

  /// Calcula o valor líquido destinado ao motorista (subtraindo a margem da plataforma).
  static double calculateDriverNetValue(double finalPrice) {
    return double.parse((finalPrice * (1.0 - platformCut)).toStringAsFixed(2));
  }
}
