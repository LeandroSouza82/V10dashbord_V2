import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/utils/responsive_layout.dart';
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
  final _clientNameCtrl = TextEditingController();
  
  String _serviceType = 'Entrega';
  String? _selectedDriverId;
  bool _isSaving = false;
  bool _isFleet = true;
  bool _loadingDrivers = true;
  final FocusNode _addressFocus = FocusNode();
  bool _isSelecting = false;

  static const _types = ['Entrega', 'Coleta', 'Serviço'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (widget.controller.drivers.isEmpty) {
      await widget.controller.fetchDrivers();
    }
    if (widget.controller.addresses.isEmpty) {
      await widget.controller.fetchAddresses();
    }
    if (mounted) setState(() => _loadingDrivers = false);
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _isSaving = true);

    final valueText = _valueCtrl.text.trim();
    final value = _isFleet ? 0.0 : (valueText.isEmpty ? 0.0 : (double.tryParse(valueText.replaceAll(',', '.')) ?? 0.0));

    final ok = await widget.controller.createRide(
      address: _addressCtrl.text.trim(),
      value: value,
      serviceType: _serviceType,
      observations: _obsCtrl.text.trim().isEmpty ? null : _obsCtrl.text.trim(),
      driverId: _selectedDriverId,
      isFrotista: _isFleet,
      clientName: _isFleet ? _clientNameCtrl.text.trim() : null,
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
    _clientNameCtrl.dispose();
    _addressFocus.dispose();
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
    final isMobile = ResponsiveLayout.isMobile(context);

    if (isMobile) {
      return Container(
        height: MediaQuery.sizeOf(context).height * 0.95,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Column(
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                _buildHeader(theme, true),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    child: Form(
                      key: _formKey,
                      child: _buildFormContent(theme),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: _buildSubmitButton(theme),
                ),
              ],
            ),
          ),
        ),
      );
    }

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
                _buildHeader(theme, false),
                const SizedBox(height: 24),
                _buildFormContent(theme),
                const SizedBox(height: 28),
                _buildSubmitButton(theme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, bool isMobile) {
    return Padding(
      padding: isMobile ? const EdgeInsets.symmetric(horizontal: 24) : EdgeInsets.zero,
      child: Row(
        children: [
          Icon(Icons.add_circle_rounded, color: theme.colorScheme.primary, size: 28),
          const SizedBox(width: 10),
          Text('Nova Corrida', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _isFleet ? 'Frotista' : 'Freelancer',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _isFleet ? const Color(0xFF3182CE) : const Color(0xFFDD6B20),
                ),
              ),
              Switch(
                value: _isFleet,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (val) => setState(() => _isFleet = val),
              ),
            ],
          ),
          if (!isMobile) ...[
            const SizedBox(width: 8),
            IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
          ],
        ],
      ),
    );
  }

  Widget _buildFormContent(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tipo de Serviço', style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<String>(
            segments: _types.map((t) => ButtonSegment(value: t, label: Text(t))).toList(),
            selected: {_serviceType},
            onSelectionChanged: (v) => setState(() => _serviceType = v.first),
            style: ButtonStyle(
              shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            ),
          ),
        ),
        const SizedBox(height: 20),

        LayoutBuilder(
          builder: (context, constraints) {
            return RawAutocomplete<String>(
              textEditingController: _addressCtrl,
              focusNode: _addressFocus,
              optionsBuilder: (TextEditingValue textEditingValue) {
                final text = textEditingValue.text;
                if (_isSelecting || text.isEmpty) {
                  return const Iterable<String>.empty();
                }
                
                // Bloqueio de reentrada: Se o texto for exatamente igual a um endereço conhecido, não sugerir nada.
                if (widget.controller.addresses.contains(text)) {
                  return const Iterable<String>.empty();
                }

                final query = text.toLowerCase();
                return widget.controller.addresses.where((address) => address.toLowerCase().contains(query)).take(5);
              },
              onSelected: (String selection) {
                setState(() => _isSelecting = true);
                
                // Atribuir texto e mover cursor para o final
                _addressCtrl.value = TextEditingValue(
                  text: selection,
                  selection: TextSelection.collapsed(offset: selection.length),
                );
                
                // Matar o foco do campo atual para fechar a lista e pular para o próximo
                FocusScope.of(context).nextFocus();
                
                // Resetar flag após estabilização
                Future.delayed(const Duration(milliseconds: 400), () {
                  if (mounted) setState(() => _isSelecting = false);
                });
              },
              fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
                return TextFormField(
                  controller: textEditingController,
                  focusNode: focusNode,
                  decoration: _inputDeco(theme, 'Endereço de coleta', Icons.location_on_outlined),
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o endereço' : null,
                  onEditingComplete: () {
                    // Trigger selection of first option if available, or just move next
                    _addressFocus.unfocus();
                    Future.delayed(const Duration(milliseconds: 100), () {
                      if (context.mounted) FocusScope.of(context).nextFocus();
                    });
                  },
                  onFieldSubmitted: (v) {
                    onFieldSubmitted();
                    setState(() => _isSelecting = true);
                    FocusScope.of(context).requestFocus(FocusNode());
                    Future.delayed(const Duration(milliseconds: 300), () {
                      if (mounted) setState(() => _isSelecting = false);
                    });
                  },
                );
              },
              optionsViewBuilder: (context, onSelected, options) {
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 8.0,
                    borderRadius: BorderRadius.circular(12),
                    color: theme.colorScheme.surface,
                    shadowColor: Colors.black.withValues(alpha: 0.1),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: constraints.maxWidth, maxHeight: 200),
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shrinkWrap: true,
                        itemCount: options.length,
                        separatorBuilder: (context, index) => Divider(height: 1, color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
                        itemBuilder: (BuildContext context, int index) {
                          final option = options.elementAt(index);
                          return InkWell(
                            onTap: () => onSelected(option),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Row(
                                children: [
                                  Icon(Icons.history_rounded, size: 18, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(option, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500))),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            );
          }
        ),
        const SizedBox(height: 16),

        if (_isFleet) ...[
          TextFormField(
            controller: _clientNameCtrl,
            decoration: _inputDeco(theme, 'Nome do Cliente', Icons.person_rounded),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o nome do cliente' : null,
          ),
          const SizedBox(height: 16),
        ] else ...[
          TextFormField(
            controller: _valueCtrl,
            decoration: _inputDeco(theme, 'Valor R\$ (obrigatório para freelancers)', Icons.attach_money_rounded),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o valor da corrida' : null,
          ),
          const SizedBox(height: 16),
        ],

        Text('Atribuir a Motorista (Opcional)', style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 8),
        _loadingDrivers
            ? const Center(child: Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))))
            : DropdownButtonFormField<String?>(
                initialValue: _selectedDriverId,
                decoration: _inputDeco(theme, 'Nenhum — disponível para freelancers', Icons.person_outline_rounded),
                isExpanded: true,
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Nenhum — disponível para freelancers', style: TextStyle(fontSize: 14))),
                  ...widget.controller.drivers.map((d) => DropdownMenuItem<String?>(
                        value: d['id'] as String,
                        child: Text(_driverName(d), style: const TextStyle(fontSize: 14)),
                      )),
                ],
                onChanged: (v) => setState(() => _selectedDriverId = v),
              ),
        const SizedBox(height: 16),

        TextFormField(
          controller: _obsCtrl,
          decoration: _inputDeco(theme, 'Observações (opcional)', Icons.notes_rounded),
          maxLines: 3,
          minLines: 2,
        ),
      ],
    );
  }

  Widget _buildSubmitButton(ThemeData theme) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: _isSaving ? null : _submit,
        style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        child: _isSaving
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
            : const Text('Criar Corrida', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }

  InputDecoration _inputDeco(ThemeData theme, String hint, IconData icon) {
    final isMobile = ResponsiveLayout.isMobile(context);
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16, 
        vertical: isMobile ? 18 : 14,
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
      ),
      errorStyle: const TextStyle(fontSize: 11, height: 0.8),
    );
  }
}
