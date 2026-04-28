import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/dashboard_controller.dart';

class CreateRideDialog extends StatefulWidget {
  final DashboardController controller;
  const CreateRideDialog({super.key, required this.controller});

  @override
  State<CreateRideDialog> createState() => _CreateRideDialogState();
}

class _CreateRideDialogState extends State<CreateRideDialog> {
  final _formKey = GlobalKey<FormState>();
  final _addressCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();
  String _serviceType = 'Entrega';
  String? _selectedDriverId;
  bool _isSaving = false;
  List<Map<String, dynamic>> _drivers = [];
  bool _loadingDrivers = true;

  static const _types = ['Entrega', 'Coleta', 'Serviço'];

  @override
  void initState() {
    super.initState();
    _loadDrivers();
  }

  Future<void> _loadDrivers() async {
    try {
      final drivers = await widget.controller.fetchDrivers();
      if (mounted) setState(() { _drivers = drivers; _loadingDrivers = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingDrivers = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final valueText = _valueCtrl.text.trim();
    final value = valueText.isEmpty ? 0.0 : (double.tryParse(valueText.replaceAll(',', '.')) ?? 0.0);

    final ok = await widget.controller.createRide(
      address: _addressCtrl.text.trim(),
      value: value,
      serviceType: _serviceType,
      observations: _obsCtrl.text.trim().isEmpty ? null : _obsCtrl.text.trim(),
      driverId: _selectedDriverId,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Corrida criada com sucesso!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao criar corrida.')),
      );
    }
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _valueCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  String _driverName(Map<String, dynamic> d) {
    final first = d['first_name'] ?? '';
    final last = d['last_name'] ?? '';
    return '$first $last'.trim();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Icon(Icons.add_circle_rounded, color: theme.colorScheme.primary, size: 28),
                    const SizedBox(width: 10),
                    Text('Nova Corrida', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
                  ],
                ),
                const SizedBox(height: 24),

                // Tipo de serviço
                Text('Tipo de Serviço', style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: _types.map((t) => ButtonSegment(value: t, label: Text(t))).toList(),
                  selected: {_serviceType},
                  onSelectionChanged: (v) => setState(() => _serviceType = v.first),
                  style: ButtonStyle(
                    shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  ),
                ),
                const SizedBox(height: 20),

                // Endereço
                TextFormField(
                  controller: _addressCtrl,
                  decoration: _inputDeco(theme, 'Endereço de coleta', Icons.location_on_outlined),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o endereço' : null,
                ),
                const SizedBox(height: 16),

                // Valor (opcional)
                TextFormField(
                  controller: _valueCtrl,
                  decoration: _inputDeco(theme, 'Valor R\$ (opcional — vazio = frotista)', Icons.attach_money_rounded),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                ),
                const SizedBox(height: 16),

                // Motorista (opcional)
                Text('Atribuir a Motorista (Opcional)', style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 8),
                _loadingDrivers
                    ? const Center(child: Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))))
                    : DropdownButtonFormField<String?>(
                        value: _selectedDriverId,
                        decoration: _inputDeco(theme, 'Nenhum — disponível para freelancers', Icons.person_outline_rounded),
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('Nenhum — disponível para freelancers', style: TextStyle(fontSize: 14))),
                          ..._drivers.map((d) => DropdownMenuItem<String?>(
                                value: d['id'] as String,
                                child: Text(_driverName(d), style: const TextStyle(fontSize: 14)),
                              )),
                        ],
                        onChanged: (v) => setState(() => _selectedDriverId = v),
                      ),
                const SizedBox(height: 16),

                // Observações
                TextFormField(
                  controller: _obsCtrl,
                  decoration: _inputDeco(theme, 'Observações (opcional)', Icons.notes_rounded),
                  maxLines: 3,
                  minLines: 2,
                ),
                const SizedBox(height: 28),

                // Botão
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _submit,
                    style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: _isSaving
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Criar Corrida', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(ThemeData theme, String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant.withOpacity(0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE53E3E)),
      ),
    );
  }
}
