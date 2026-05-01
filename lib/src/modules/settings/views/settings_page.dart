import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../controllers/settings_controller.dart';
import '../../../core/constants/mapbox_config.dart';

class SettingsPage extends StatefulWidget {
  final SettingsController controller;
  const SettingsPage({super.key, required this.controller});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _addressCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _addressCtrl.text = widget.controller.baseAddress;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Configurações de Logística',
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Personalize como o sistema de despacho se comporta.',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
              ),
              const SizedBox(height: 32),

              // Modo Central de Logística
              _buildSection(
                theme,
                title: 'Modo Central de Logística (Hub)',
                subtitle: 'Fixa o endereço de coleta para todas as novas corridas.',
                child: Column(
                  children: [
                    SwitchListTile(
                      value: widget.controller.useBaseLocation,
                      onChanged: (val) => widget.controller.updateHubMode(val),
                      title: const Text('Ativar Modo Central', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('Oculta o campo de coleta na criação de rotas.'),
                      contentPadding: EdgeInsets.zero,
                    ),
                    if (widget.controller.useBaseLocation) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _addressCtrl,
                        decoration: InputDecoration(
                          labelText: 'Endereço da Central / Galpão',
                          hintText: 'Digite o endereço completo...',
                          prefixIcon: const Icon(Icons.hub_rounded),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          suffixIcon: IconButton(
                            icon: _isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_rounded),
                            onPressed: _saveBaseAddress,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (widget.controller.baseLat != null)
                        Row(
                          children: [
                            Icon(Icons.check_circle_rounded, size: 14, color: Colors.green.shade600),
                            const SizedBox(width: 4),
                            Text(
                              'Coordenadas fixadas: ${widget.controller.baseLat!.toStringAsFixed(4)}, ${widget.controller.baseLng!.toStringAsFixed(4)}',
                              style: TextStyle(fontSize: 11, color: Colors.green.shade700, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSection(ThemeData theme, {required String title, required String subtitle, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Future<void> _saveBaseAddress() async {
    final address = _addressCtrl.text.trim();
    if (address.isEmpty) return;

    setState(() => _isSaving = true);
    
    // Use the geocoding logic (In a real app, move this to a Service)
    // For now, I'll use the same logic as in CreateRideDialog
    try {
      final pos = await _geocode(address);
      if (pos != null) {
        await widget.controller.updateBaseAddress(address, lat: pos['lat'], lng: pos['lng']);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Endereço da central atualizado com sucesso!')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Não foi possível geocodificar o endereço.'), backgroundColor: Colors.orange),
          );
          // Still save the address string even if geocoding fails? 
          // Better keep it but warn.
          await widget.controller.updateBaseAddress(address);
        }
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<Map<String, double>?> _geocode(String address) async {
    final token = MapboxConfig.token;
    try {
      final url = 'https://api.mapbox.com/geocoding/v5/mapbox.places/${Uri.encodeComponent(address)}.json?access_token=$token&limit=1';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['features'] != null && data['features'].isNotEmpty) {
          final center = data['features'][0]['center'];
          return {'lng': center[0], 'lat': center[1]};
        }
      }
    } catch (e) {
      debugPrint('Geocoding error in Settings: $e');
    }
    return null;
  }
}
