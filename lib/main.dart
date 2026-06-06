import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'src/core/constants/supabase_config.dart';
import 'src/modules/dashboard/views/dashboard_page.dart';

/// Boot sequence:
///  1. WidgetsBinding
///  2. Load .env  ← runtime credentials (no --dart-define needed)
///  3. Validate URL + Key
///  4. Supabase.initialize()
///  5. runApp()
///
/// If any step fails the app renders a non-crashing error screen.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Step 1: Load .env file from Flutter assets ──────────────────────────
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('⚠️  .env não encontrado ou ilegível: $e');
    // Continue — credentials will be empty and caught below.
  }

  // ── Step 2: Validate credentials ────────────────────────────────────────
  final url = SupabaseConfig.url;
  final anonKey = SupabaseConfig.anonKey;

  if (url.isEmpty || anonKey.isEmpty) {
    debugPrint('❌ ERRO CRÍTICO: Credenciais do Supabase ausentes no .env');
    runApp(const _MissingConfigApp());
    return; // ← Hard stop. DashboardPage never built.
  }

  // ── Step 3: Initialize Supabase ─────────────────────────────────────────
  try {
    await Supabase.initialize(url: url, anonKey: anonKey);
    debugPrint('✅ Supabase inicializado com sucesso.');
  } catch (e) {
    debugPrint('❌ Falha ao inicializar Supabase: $e');
    runApp(const _MissingConfigApp());
    return; // ← Hard stop on SDK failure.
  }

  // ── Step 4: App is safe to boot ─────────────────────────────────────────
  runApp(const V10DashboardApp());
}

// ─── Main application ───────────────────────────────────────────────────────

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

// ─── Friendly error screen shown when .env / Supabase config is missing ─────

class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF1A202C),
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: const Color(0xFF2D3748),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE53E3E), width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 56, color: Color(0xFFFC8181)),
                const SizedBox(height: 20),
                const Text(
                  'Configuração ausente',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'As credenciais do Supabase não foram encontradas.\n'
                  'Verifique o arquivo .env na raiz do projeto:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFCBD5E0), fontSize: 14),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A202C),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'SUPABASE_URL=https://xxxx.supabase.co\n'
                    'SUPABASE_ANON_KEY=seu_anon_key_aqui',
                    style: TextStyle(
                      color: Color(0xFF68D391),
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
