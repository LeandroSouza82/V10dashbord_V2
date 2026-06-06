// Painel de formulário para criação e edição de corridas.
// Gerencia a entrada de dados e visibilidade adaptativa para Frota Própria.
import 'package:flutter/material.dart';
import 'endereco_autocomplete_field.dart';

class RideFormPanel extends StatelessWidget {
  final TextEditingController clientNameCtrl;
  final TextEditingController origemCtrl;
  final TextEditingController destinoCtrl;
  final TextEditingController valorCtrl;
  final TextEditingController obsCtrl;
  final FocusNode? valorFocusNode;

  final String serviceType;
  final void Function(String) onServiceTypeChanged;

  final double latConfirmada;
  final bool isFromHistory;
  final bool isFrotaPropria;
  final double valorSugerido;
  final double effectiveFloor;

  final VoidCallback onOrigemChanged;
  final VoidCallback? onDestinoChanged;
  final ValueChanged<PlaceResult>? onOrigemSelected;
  final ValueChanged<PlaceResult>? onDestinoSelected;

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
    required this.isFrotaPropria,
    required this.valorSugerido,
    required this.effectiveFloor,
    required this.onOrigemChanged,
    this.onDestinoChanged,
    this.onOrigemSelected,
    this.onDestinoSelected,
    this.valorFocusNode,
  });

  InputDecoration _inputDeco(ThemeData theme, String hint, IconData icon, {String? helper}) {
    return InputDecoration(
      hintText: hint,
      helperText: helper,
      helperStyle: helper != null ? const TextStyle(fontWeight: FontWeight.w700, color: Colors.green) : null,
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
    
    final double currentVal = double.tryParse(valorCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final bool canDecrement = currentVal > effectiveFloor;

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
          // Origem com Autocomplete
          EnderecoAutocompleteField(
            controller: origemCtrl,
            hintText: 'Endereço de Origem (Coleta)',
            icon: Icons.location_on,
            validator: (v) => v == null || v.trim().isEmpty ? 'Obrigatório' : null,
            onSelected: onOrigemSelected,
            onChanged: (_) => onOrigemChanged(),
          ),
          const SizedBox(height: 16),
        ],

        // Destino
        EnderecoAutocompleteField(
          controller: destinoCtrl,
          hintText: 'Endereço de Destino (Entrega)',
          icon: Icons.flag,
          validator: (v) => v == null || v.trim().isEmpty ? 'Obrigatório' : null,
          onSelected: onDestinoSelected,
          onChanged: (_) => onDestinoChanged?.call(),
        ),
        const SizedBox(height: 16),

        if (!isFrotaPropria) ...[
          // Valor
          Row(
            children: [
              IconButton(
                icon: Icon(
                  Icons.remove_circle_outline, 
                  color: canDecrement ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                onPressed: canDecrement
                  ? () {
                      final newVal = currentVal - 1.0;
                      if (newVal >= effectiveFloor) {
                        valorCtrl.text = newVal.toStringAsFixed(2);
                      } else {
                        valorCtrl.text = effectiveFloor.toStringAsFixed(2);
                      }
                    }
                  : null,
              ),
              Expanded(
                child: TextFormField(
                  controller: valorCtrl,
                  focusNode: valorFocusNode,
                  decoration: _inputDeco(
                    theme,
                    'Valor R\$ (Opcional)',
                    Icons.attach_money,
                    helper: valorSugerido > 0 ? 'Valor Sugerido: R\$ ${valorSugerido.toStringAsFixed(2)}' : null,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
              IconButton(
                icon: Icon(Icons.add_circle_outline, color: theme.colorScheme.primary),
                onPressed: () {
                  final currentValParsed = double.tryParse(valorCtrl.text.replaceAll(',', '.')) ?? 7.0;
                  final newVal = currentValParsed + 1.0;
                  valorCtrl.text = newVal.toStringAsFixed(2);
                },
              ),
            ],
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
