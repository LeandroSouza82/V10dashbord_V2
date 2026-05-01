import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../../models/ride_model.dart';
import '../../controllers/dashboard_controller.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/services/mapbox_service.dart';
import '../../../settings/controllers/settings_controller.dart';

class CreateRideDialog extends StatefulWidget {
  final DashboardController controller;
  final SettingsController? settingsController;
  final RideModel? ride;

  const CreateRideDialog({
    super.key, 
    required this.controller, 
    this.settingsController,
    this.ride,
  });

  @override
  State<CreateRideDialog> createState() => _CreateRideDialogState();
}

class _CreateRideDialogState extends State<CreateRideDialog> {
  final _formKey = GlobalKey<FormState>();
  final _addressCtrl = TextEditingController();
  final _deliveryAddressCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();
  final _clientNameCtrl = TextEditingController();
  
  String _serviceType = 'Entrega';
  bool _isSaving = false;
  bool _isDirectDispatch = true;
  String? _selectedDriverId;
  final FocusNode _addressFocus = FocusNode();
  final FocusNode _deliveryFocus = FocusNode();
  bool _isSelecting = false;
  bool _isCalculating = false;
  bool _isGeocoding = false;

  static const _types = ['Entrega', 'Coleta', 'Serviço'];

  @override
  void initState() {
    super.initState();
    if (widget.ride != null) {
      _addressCtrl.text = widget.ride!.pickupAddress ?? '';
      _deliveryAddressCtrl.text = widget.ride!.deliveryAddress ?? '';
      _valueCtrl.text = widget.ride!.driverValue.toString();
      _obsCtrl.text = widget.ride!.observations ?? '';
      _clientNameCtrl.text = widget.ride!.clientName ?? '';
      _serviceType = widget.ride!.serviceType[0].toUpperCase() + widget.ride!.serviceType.substring(1);
      _isDirectDispatch = widget.ride!.driverId != null;
      _selectedDriverId = widget.ride!.driverId;
    }
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    if (widget.controller.addresses.isEmpty) {
      widget.controller.fetchAddresses();
    }
    if (widget.controller.drivers.isEmpty) {
      widget.controller.fetchDrivers();
    }
  }

  bool get _isHubMode => widget.settingsController?.useBaseLocation ?? false;

  Future<void> _calculateSuggestedPrice() async {
    final pickup = _isHubMode 
        ? (widget.settingsController?.baseAddress ?? '').trim()
        : _addressCtrl.text.trim();
    final delivery = _deliveryAddressCtrl.text.trim();
    
    if (pickup.isEmpty || delivery.isEmpty) return;

    setState(() => _isCalculating = true);
    
    try {
      final lowerPickup = pickup.toLowerCase();
      final hasCentralCoords = widget.settingsController?.baseLat != null && widget.settingsController?.baseLng != null;

      Map<String, double>? pPos;
      Map<String, double>? dPos;

      if ((_isHubMode || lowerPickup.contains('central')) && hasCentralCoords) {
        pPos = {'lat': widget.settingsController!.baseLat!, 'lng': widget.settingsController!.baseLng!};
      } else {
        pPos = await MapboxService.geocode(pickup);
      }
          
      dPos = await MapboxService.geocode(delivery);

      if (pPos != null && dPos != null) {
        final distance = Geolocator.distanceBetween(
          pPos['lat']!, pPos['lng']!,
          dPos['lat']!, dPos['lng']!
        );

        final km = distance / 1000;
        final price = km * 1.80;
        _valueCtrl.text = price.toStringAsFixed(2);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCalculating = false);
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _isSaving = true);

    try {
      final pickupAddress = _isHubMode 
          ? (widget.settingsController?.baseAddress ?? '').trim()
          : _addressCtrl.text.trim();
      final deliveryAddress = _deliveryAddressCtrl.text.trim();

      // Geocodificação obrigatória antes de salvar
      setState(() => _isGeocoding = true);
      Map<String, double>? pPos;
      Map<String, double>? dPos;
      
      try {
        final lowerPickup = pickupAddress.toLowerCase();
        final hasCentralCoords = widget.settingsController?.baseLat != null && widget.settingsController?.baseLng != null;

        // Se for "Central" ou modo Hub estiver ativo, usa as coordenadas salvas
        if ((_isHubMode || lowerPickup.contains('central')) && hasCentralCoords) {
          pPos = {'lat': widget.settingsController!.baseLat!, 'lng': widget.settingsController!.baseLng!};
          print('>>> [GEO] Ignorando geocoding: Usando coordenadas da Central salvas nas configurações.');
        } else {
          pPos = await MapboxService.geocode(pickupAddress);
        }
            
        dPos = await MapboxService.geocode(deliveryAddress);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isGeocoding = false;
          _isSaving = false;
        });
        return;
      } finally {
        if (mounted && _isGeocoding) setState(() => _isGeocoding = false);
      }

      // Se falhar, avisamos mas permitimos continuar (conforme pedido)
      if (pPos == null || dPos == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Atenção: Não encontramos o ponto exato. Verifique o número da casa ou tente uma rua próxima.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        }
      }

      final valueText = _valueCtrl.text.trim();
      final value = _isDirectDispatch ? 0.0 : (valueText.isEmpty ? 0.0 : (double.tryParse(valueText.replaceAll(',', '.')) ?? 0.0));

      final bool ok;
      if (widget.ride != null) {
        ok = await widget.controller.updateRide(widget.ride!.id, {
          'pickup_address': pickupAddress,
          'delivery_address': deliveryAddress,
          'pickup_lat': pPos?['lat'],
          'pickup_lng': pPos?['lng'],
          // Adicionar destino lat/lng se a tabela suportar futuramente
          'driver_value': value,
          'service_type': _serviceType.trim().toLowerCase(),
          'observations': _obsCtrl.text.trim().isEmpty ? null : _obsCtrl.text.trim(),
          'client_name': _isDirectDispatch ? _clientNameCtrl.text.trim() : null,
          'driver_id': _isDirectDispatch ? _selectedDriverId : null,
          'status': _isDirectDispatch ? 'despachada' : 'pending',
        });
      } else {
        ok = await widget.controller.createRide(
          address: pickupAddress,
          deliveryAddress: deliveryAddress,
          value: value,
          serviceType: _serviceType,
          observations: _obsCtrl.text.trim().isEmpty ? null : _obsCtrl.text.trim(),
          clientName: _isDirectDispatch ? _clientNameCtrl.text.trim() : null,
          driverId: _isDirectDispatch ? _selectedDriverId : null,
          status: _isDirectDispatch ? 'despachada' : 'pending',
          pickupLat: pPos?['lat'],
          pickupLng: pPos?['lng'],
        );
      }

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (ok) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.ride != null ? 'Corrida atualizada!' : 'Corrida criada com sucesso!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.ride != null ? 'Erro ao atualizar corrida.' : 'Erro ao criar corrida.')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro inesperado: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _deliveryAddressCtrl.dispose();
    _valueCtrl.dispose();
    _obsCtrl.dispose();
    _clientNameCtrl.dispose();
    _addressFocus.dispose();
    _deliveryFocus.dispose();
    super.dispose();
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
                _isDirectDispatch ? 'Despacho Direto' : 'Deixar Pendente',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _isDirectDispatch ? const Color(0xFF3182CE) : const Color(0xFFDD6B20),
                ),
              ),
              Switch(
                value: _isDirectDispatch,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (val) => setState(() {
                  _isDirectDispatch = val;
                  if (!val) _selectedDriverId = null;
                }),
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

        if (!_isHubMode)
          LayoutBuilder(
            builder: (context, constraints) {
              return RawAutocomplete<String>(
                textEditingController: _addressCtrl,
                focusNode: _addressFocus,
                optionsBuilder: (TextEditingValue textEditingValue) {
                  final text = textEditingValue.text;
                  if (_isSelecting || text.isEmpty) return const Iterable<String>.empty();
                  if (widget.controller.addresses.contains(text)) return const Iterable<String>.empty();
                  final query = text.toLowerCase();
                  return widget.controller.addresses.where((address) => address.toLowerCase().contains(query)).take(5);
                },
                onSelected: (String selection) {
                  setState(() => _isSelecting = true);
                  _addressCtrl.value = TextEditingValue(
                    text: selection,
                    selection: TextSelection.collapsed(offset: selection.length),
                  );
                  FocusScope.of(context).nextFocus();
                  Future.delayed(const Duration(milliseconds: 400), () {
                    if (mounted) setState(() => _isSelecting = false);
                  });
                },
                fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
                  return TextFormField(
                    controller: textEditingController,
                    focusNode: focusNode,
                    decoration: _inputDeco(theme, 'Endereço de coleta (Origem)', Icons.location_on_outlined),
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o endereço' : null,
                    onEditingComplete: () {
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
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                Icon(Icons.hub_rounded, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Modo Central Ativo',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                      ),
                      Text(
                        widget.settingsController?.baseAddress ?? 'Endereço da Central',
                        style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),

        TextFormField(
          controller: _deliveryAddressCtrl,
          focusNode: _deliveryFocus,
          decoration: _inputDeco(theme, 'Endereço de entrega (Destino)', Icons.local_shipping_outlined),
          textInputAction: TextInputAction.next,
          onEditingComplete: () {
            _deliveryFocus.unfocus();
            _calculateSuggestedPrice();
          },
        ),
        const SizedBox(height: 12),

        InkWell(
          onTap: _isCalculating ? null : _calculateSuggestedPrice,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _isCalculating 
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(Icons.calculate_outlined, size: 16, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  _isCalculating ? 'Calculando...' : 'Calcular Preço Sugerido',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: theme.colorScheme.primary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        if (_isDirectDispatch) ...[
          TextFormField(
            controller: _clientNameCtrl,
            decoration: _inputDeco(theme, 'Nome do Cliente', Icons.person_rounded),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o nome do cliente' : null,
          ),
          const SizedBox(height: 16),
          
          Text('Atribuir Motorista', style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) {
              final companyDrivers = widget.controller.drivers.where((d) => d.isCompanyDriver).toList();
              if (companyDrivers.isEmpty && widget.controller.isLoadingDrivers) return const Center(child: LinearProgressIndicator());
              if (companyDrivers.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 18, color: theme.colorScheme.error),
                      const SizedBox(width: 8),
                      const Text('Nenhum motorista da empresa cadastrado', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                    ],
                  ),
                );
              }

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedDriverId,
                    hint: const Text('Selecione um motorista...'),
                    items: companyDrivers.map((d) {
                      return DropdownMenuItem<String>(
                        value: d.id,
                        child: Text(d.fullName),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedDriverId = val),
                  ),
                ),
              );
            },
          ),
        ] else ...[
          TextFormField(
            controller: _valueCtrl,
            decoration: _inputDeco(theme, 'Valor R\$ (obrigatório para freelancers)', Icons.attach_money_rounded),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o valor' : null,
          ),
        ],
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
        onPressed: (_isSaving || _isGeocoding) ? null : _submit,
        style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        child: (_isSaving || _isGeocoding)
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
                  if (_isGeocoding) ...[
                    const SizedBox(width: 12),
                    const Text('Localizando no mapa...', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ],
              )
            : Text(widget.ride != null ? 'Atualizar Corrida' : 'Criar Corrida', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
