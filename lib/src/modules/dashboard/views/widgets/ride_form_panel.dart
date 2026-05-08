// Painel de formulário para criação e edição de corridas.
// Gerencia a entrada de dados e visibilidade adaptativa para Frota Própria.
import 'package:flutter/material.dart';

class RideFormPanel extends StatelessWidget {
  final TextEditingController clientNameCtrl;
  final TextEditingController origemCtrl;
  final TextEditingController destinoCtrl;
  final TextEditingController valorCtrl;
  final TextEditingController obsCtrl;

  final String serviceType;
  final void Function(String) onServiceTypeChanged;

  final double latConfirmada;
  final bool isFromHistory;
  final bool isSearching;
  final bool isFrotaPropria;

  final VoidCallback onBuscarCoordenadas;
  final VoidCallback onOrigemChanged;

  const RideFormPanel({
    super.key,
    required this.clientNameCtrl,
    required this.origemCtrl,
    required this.destinoCtrl,
    required this.valorCtrl,
    required this.obsCtrl,
    required this.serviceType,
    required this.onServiceTypeChanged,
    required this.latConfirmada,
    required this.isFromHistory,
    required this.isSearching,
    required this.isFrotaPropria,
    required this.onBuscarCoordenadas,
    required this.onOrigemChanged,
  });

  InputDecoration _inputDeco(ThemeData theme, String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 22, color: theme.colorScheme.primary.withValues(alpha: 0.8)),
      filled: true,
      fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: theme.colorScheme.primary, width: 2.0),
      ),
      errorStyle: const TextStyle(height: 0.8),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tipo de Serviço
        Text('Tipo de Serviço', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: theme.colorScheme.primary)),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Entrega', label: Text('Entrega', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
              ButtonSegment(value: 'Coleta', label: Text('Coleta', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
              ButtonSegment(value: 'Serviço', label: Text('Serviço', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
            ],
            selected: {serviceType},
            onSelectionChanged: (v) => onServiceTypeChanged(v.first),
            style: ButtonStyle(
              shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Cliente
        TextFormField(
          controller: clientNameCtrl,
          decoration: _inputDeco(theme, 'Nome do Cliente', Icons.person),
        ),
        const SizedBox(height: 16),

        if (!isFrotaPropria) ...[
          // Origem com Botão Interno
          TextFormField(
            controller: origemCtrl,
            decoration: _inputDeco(theme, 'Endereço de Origem (Coleta)', Icons.location_on).copyWith(
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 8.0, top: 8.0, bottom: 8.0),
                child: FilledButton.icon(
                  onPressed: isSearching ? null : onBuscarCoordenadas,
                  icon: isSearching 
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Icon(Icons.search, size: 18),
                  label: const Text('Buscar', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ),
            onChanged: (_) => onOrigemChanged(),
            validator: (v) => v == null || v.trim().isEmpty ? 'Obrigatório' : null,
          ),
          const SizedBox(height: 8),
          
          // Indicador GPS Elegante
          Row(
            children: [
              Icon(
                latConfirmada == 0.0 ? Icons.error_outline : Icons.check_circle,
                size: 16,
                color: latConfirmada == 0.0 ? theme.colorScheme.error : Colors.green,
              ),
              const SizedBox(width: 8),
              Text(
                latConfirmada == 0.0 
                  ? 'GPS Pendente (Clique em Buscar)' 
                  : (isFromHistory ? 'GPS Capturado (Via Histórico)' : 'GPS Capturado e Validado'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: latConfirmada == 0.0 ? theme.colorScheme.error : Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],

        // Destino
        TextFormField(
          controller: destinoCtrl,
          decoration: _inputDeco(theme, 'Endereço de Destino (Entrega)', Icons.flag),
        ),
        const SizedBox(height: 16),

        if (!isFrotaPropria) ...[
          // Valor
          TextFormField(
            controller: valorCtrl,
            decoration: _inputDeco(theme, 'Valor R\$ (Opcional)', Icons.attach_money),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 16),
        ],

        // Observações
        TextFormField(
          controller: obsCtrl,
          decoration: _inputDeco(theme, 'Observações', Icons.notes),
          maxLines: 2,
        ),
      ],
    );
  }
}
