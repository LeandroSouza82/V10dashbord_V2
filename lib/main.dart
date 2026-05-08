import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'src/core/constants/supabase_config.dart';
import 'src/modules/dashboard/views/dashboard_page.dart';

/// Entry point for the V10 Dashboard application.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await dotenv.load(fileName: ".env");

  // Initialize Supabase client
  if (SupabaseConfig.url.isEmpty || SupabaseConfig.anonKey.isEmpty) {
    debugPrint('❌ ERRO CRÍTICO: Configurações do Supabase ausentes!');
  } else {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      );
    } catch (e) {
      debugPrint('❌ ERRO ao iniciar Supabase: $e');
    }
  }

  runApp(const V10DashboardApp());
}

/// Root widget of the application.
class V10DashboardApp extends StatelessWidget {
  const V10DashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'V10 Gestão',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueGrey,
        brightness: Brightness.light,
      ),
      home: const DashboardPage(),
    );
  }
}
