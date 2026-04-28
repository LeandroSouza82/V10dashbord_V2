import 'package:flutter/material.dart';

class AppTheme {
  // Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF5F7FA), // Fundo levemente acinzentado
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF2D3748), // Slate escuro
        secondary: Color(0xFF3182CE), // Azul limpo e moderno
        surface: Colors.white,
        onSurface: Color(0xFF1A202C), // Texto escuro com alto contraste
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1A202C),
          letterSpacing: -1.0,
        ),
        displayMedium: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1A202C),
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1A202C),
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.normal,
          color: Color(0xFF4A5568),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0, // Sombra suave através de boxShadow em Container ou soft elevation
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1), // Borda sutil
        ),
        margin: EdgeInsets.zero,
      ),
    );
  }

  // Dark Theme
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF1A202C), // Fundo escuro suave
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF63B3ED), // Azul claro
        secondary: Color(0xFFE2E8F0), // Slate claro
        surface: Color(0xFF2D3748), // Superfícies um pouco mais claras
        onSurface: Color(0xFFF7FAFC), // Texto claro com alto contraste
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.bold,
          color: Color(0xFFF7FAFC),
          letterSpacing: -1.0,
        ),
        displayMedium: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.bold,
          color: Color(0xFFF7FAFC),
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Color(0xFFF7FAFC),
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.normal,
          color: Color(0xFFA0AEC0),
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF2D3748),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF4A5568), width: 1), // Borda sutil
        ),
        margin: EdgeInsets.zero,
      ),
    );
  }
}
