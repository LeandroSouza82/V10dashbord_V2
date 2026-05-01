import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'src/modules/dashboard/views/dashboard_page.dart';

/// Entry point for the V10 Dashboard application.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await dotenv.load(fileName: ".env");

  // Initialize Supabase client
  await Supabase.initialize(
    url: 'https://jribfmilbdzxisaajqgm.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImpyaWJmbWlsYmR6eGlzYWFqcWdtIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYwODc3MDAsImV4cCI6MjA5MTY2MzcwMH0.-xEm66r646ujc1SgPqzvFjkS613Nljixacy5sZMdX3I',
  );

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
