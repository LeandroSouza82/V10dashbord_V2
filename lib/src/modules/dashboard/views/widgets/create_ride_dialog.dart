// Orquestrador principal do diálogo de criação de corridas.
// Gerencia o estado, orquestra sub-painéis e lida com persistência de modos.
import 'package:flutter/material.dart';
import '../../models/ride_model.dart';
import '../../controllers/dashboard_controller.dart';
import '../../../../core/services/mapbox_service.dart';
import '../../../settings/controllers/settings_controller.dart';
import 'ride_form_panel.dart';
import 'ride_history_panel.dart';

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

  late final TextEditingController _clientNameCtrl;
  late final TextEditingController _origemCtrl;
  late final TextEditingController _destinoCtrl;
  late final TextEditingController _valorCtrl;
  late final TextEditingController _obsCtrl;

  double _latConfirmada = 0.0;
  double _lngConfirmada = 0.0;
  bool _isFromHistory = false;

  String _serviceType = 'Entrega';
  bool _isSearching = false;
  bool _isSaving = false;
  bool _showHistory = false;
  bool _isFrotaPropria = false;

  @override
  void initState() {
    super.initState();
    _clientNameCtrl = TextEditingController(text: widget.ride?.clientName ?? '');
    _origemCtrl = TextEditingController(text: widget.ride?.pickupAddress ?? '');
    _destinoCtrl = TextEditingController(text: widget.ride?.deliveryAddress ?? '');
    _valorCtrl = TextEditingController(text: (widget.ride?.driverValue ?? 0) > 0 ? widget.ride!.driverValue.toString() : '');
    _obsCtrl = TextEditingController(text: widget.ride?.observations ?? '');

    if (widget.ride != null) {
      _latConfirmada = widget.ride!.pickupLat;
      _lngConfirmada = widget.ride!.pickupLng;
      final st = widget.ride!.serviceType;
      _serviceType = ['Entrega', 'Coleta', 'Serviço'].contains(st) ? st : 'Entrega';
    } else {
      // Carrega estado persistente do controller se for nova corrida
      _isFrotaPropria = widget.controller.keepFrotaPropriaActive;
      if (_isFrotaPropria) {
        final sc = widget.settingsController;
        if (sc != null) {
          _origemCtrl.text = sc.baseAddress;
          _latConfirmada = sc.baseLat ?? 0.0;
          _lngConfirmada = sc.baseLng ?? 0.0;
        }
        _valorCtrl.text = '0.0';
      }
    }
  }

  @override
  void dispose() {
    _clientNameCtrl.dispose();
    _origemCtrl.dispose();
    _destinoCtrl.dispose();
    _valorCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  Future<void> _buscarCoordenadas() async {
    final text = _origemCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSearching = true);

    try {
      final coords = await MapboxService.geocode(text);
      if (coords != null) {
        setState(() {
          _latConfirmada = coords['lat']!;
          _lngConfirmada = coords['lng']!;
          _isFromHistory = false;
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Coordenadas não encontradas no Mapbox')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao buscar coordenadas: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _submit() async {
    if (_latConfirmada == 0.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Busque as coordenadas primeiro!')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final valueText = _valorCtrl.text.replaceAll(',', '.');
      final value = double.tryParse(valueText) ?? 0.0;

      bool ok;
      if (widget.ride != null) {
        ok = await widget.controller.updateRide(widget.ride!.id, {
          'client_name': _clientNameCtrl.text.trim(),
          'service_type': _serviceType,
          'pickup_address': _origemCtrl.text.trim(),
          'pickup_lat': _latConfirmada,
          'pickup_lng': _lngConfirmada,
          'delivery_address': _destinoCtrl.text.trim(),
          'driver_value': value,
          'observations': _obsCtrl.text.trim(),
        });
      } else {
        ok = await widget.controller.createRide(
          clientName: _clientNameCtrl.text.trim(),
          serviceType: _serviceType,
          address: _origemCtrl.text.trim(),
          pickupLat: _latConfirmada,
          pickupLng: _lngConfirmada,
          deliveryAddress: _destinoCtrl.text.trim(),
          value: value,
          observations: _obsCtrl.text.trim(),
        );
      }

      if (mounted) {
        if (ok) {
          Navigator.of(context).pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Erro ao salvar a corrida no banco.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro inesperado: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _preencherDoHistorico(RideModel ride) {
    setState(() {
      _clientNameCtrl.text = ride.clientName ?? '';
      _origemCtrl.text = ride.pickupAddress ?? '';
      _destinoCtrl.text = ride.deliveryAddress ?? '';
      _valorCtrl.text = ride.driverValue > 0 ? ride.driverValue.toString() : '';
      _obsCtrl.text = ride.observations ?? '';

      _latConfirmada = ride.pickupLat;
      _lngConfirmada = ride.pickupLng;
      _isFromHistory = true;

      final st = ride.serviceType;
      _serviceType = ['Entrega', 'Coleta', 'Serviço'].contains(st) ? st : 'Entrega';
    });
  }

  void _handleRideSelected(RideModel ride, {bool closeSheet = false}) {
    _preencherDoHistorico(ride);
    if (closeSheet) {
      Navigator.of(context).pop();
    }
  }

  void _onOrigemChanged() {
    if (_latConfirmada != 0.0) {
      setState(() {
        _latConfirmada = 0.0;
        _lngConfirmada = 0.0;
        _isFromHistory = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final historyRides = widget.controller.rides
        .where((r) => r.pickupAddress != null && r.pickupAddress!.isNotEmpty)
        .take(20)
        .toList();

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 600;
    
    final maxAllowedWidth = screenWidth * 0.95;
    final targetWidth = (_showHistory && !isMobile) ? 900.0 : 500.0;
    final width = targetWidth > maxAllowedWidth ? maxAllowedWidth : targetWidth;

    void openMobileHistory() {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Container(
          height: MediaQuery.sizeOf(context).height * 0.75,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: RideHistoryPanel(
                  history: historyRides,
                  onRideSelected: (ride) => _handleRideSelected(ride, closeSheet: true),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: width,
        constraints: const BoxConstraints(maxHeight: 750),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            )
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Lado Esquerdo (Formulário)
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.all(28.0),
                child: Column(
                  children: [
                    // Header
                    Row(
                      children: [
                        Icon(Icons.add_circle_rounded, color: theme.colorScheme.primary, size: 28),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.ride != null ? 'Editar Corrida' : 'Nova Corrida',
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        
                        // Botão Frota Própria
                        FilterChip(
                          label: const Text('Frota Própria', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          selected: _isFrotaPropria,
                          onSelected: (val) {
                            setState(() {
                              _isFrotaPropria = val;
                              widget.controller.keepFrotaPropriaActive = val; // Persiste no controller
                              
                              if (val) {
                                // Inteligência de GPS: Carrega dados da central
                                final sc = widget.settingsController;
                                if (sc != null) {
                                  _origemCtrl.text = sc.baseAddress;
                                  _latConfirmada = sc.baseLat ?? 0.0;
                                  _lngConfirmada = sc.baseLng ?? 0.0;
                                }
                                _valorCtrl.text = '0.0';
                              } else {
                                // Limpa se desativar (opcional, ou volta ao original se for edição)
                                if (widget.ride == null) {
                                  _origemCtrl.clear();
                                  _latConfirmada = 0.0;
                                  _lngConfirmada = 0.0;
                                  _valorCtrl.clear();
                                }
                              }
                            });
                          },
                          selectedColor: theme.colorScheme.primaryContainer,
                          checkmarkColor: theme.colorScheme.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        const SizedBox(width: 8),

                        FilledButton.tonalIcon(
                          onPressed: () {
                            if (isMobile) {
                              openMobileHistory();
                            } else {
                              setState(() => _showHistory = !_showHistory);
                            }
                          },
                          icon: Icon((_showHistory && !isMobile) ? Icons.history_toggle_off : Icons.history, size: 18),
                          label: Text((_showHistory && !isMobile) ? 'Ocultar' : 'Histórico'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        if (!isMobile) const SizedBox(width: 8),
                        if (!isMobile)
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.pop(context),
                            splashRadius: 24,
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // Body do Formulário
                    Expanded(
                      child: SingleChildScrollView(
                        child: Form(
                          key: _formKey,
                          child: RideFormPanel(
                            clientNameCtrl: _clientNameCtrl,
                            origemCtrl: _origemCtrl,
                            destinoCtrl: _destinoCtrl,
                            valorCtrl: _valorCtrl,
                            obsCtrl: _obsCtrl,
                            serviceType: _serviceType,
                            onServiceTypeChanged: (v) => setState(() => _serviceType = v),
                            latConfirmada: _latConfirmada,
                            isFromHistory: _isFromHistory,
                            isSearching: _isSearching,
                            isFrotaPropria: _isFrotaPropria,
                            onBuscarCoordenadas: _buscarCoordenadas,
                            onOrigemChanged: _onOrigemChanged,
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    // Botão Salvar
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _isSaving ? null : _submit,
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _isSaving
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : Text(
                                _isFrotaPropria 
                                  ? 'Despachar Frota' 
                                  : (widget.ride != null ? 'Atualizar Corrida' : 'Criar Corrida'),
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Lado Direito (Painel de Histórico)
            if (_showHistory && !isMobile) ...[
              VerticalDivider(width: 1, thickness: 1, color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
              Expanded(
                flex: 4,
                child: RideHistoryPanel(
                  history: historyRides,
                  onRideSelected: (ride) => _handleRideSelected(ride, closeSheet: false),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
