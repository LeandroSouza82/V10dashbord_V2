import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PlaceResult {
  final String placeName;
  final List<double> center;
  final String source;

  const PlaceResult({
    required this.placeName,
    required this.center,
    required this.source,
  });

  Map<String, double>? get coordinates {
    if (center.length >= 2) return {'lat': center[1], 'lng': center[0]};
    return null;
  }
}

/// Autocomplete blindado com busca real e Strict Schema no banco local
class EnderecoAutocompleteField extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hintText;
  final IconData icon;
  final String? Function(String?)? validator;
  final ValueChanged<PlaceResult>? onSelected;
  final VoidCallback? onEditingComplete;
  final bool initialValueHasLocation;
  final InputDecoration? decoration;
  final ValueChanged<String>? onChanged;

  const EnderecoAutocompleteField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText = 'Digite o endereço...',
    this.icon = Icons.location_on_outlined,
    this.validator,
    this.onSelected,
    this.onEditingComplete,
    this.initialValueHasLocation = false,
    this.decoration,
    this.onChanged,
  });

  @override
  State<EnderecoAutocompleteField> createState() =>
      _EnderecoAutocompleteFieldState();
}

class _EnderecoAutocompleteFieldState extends State<EnderecoAutocompleteField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  Timer? _debounce;
  String _lastQuery = '';
  bool _isSelecting = false;
  bool _isLoading = false;
  bool _isValid = false;

  List<PlaceResult> _suggestions = [];
  bool _showOverlay = false;
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;

  final String _mapboxToken = dotenv.env['MAPBOX_ACCESS_TOKEN'] ?? '';

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = widget.focusNode ?? FocusNode();
    _isValid = widget.initialValueHasLocation;
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant EnderecoAutocompleteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller && widget.controller != null) {
      _controller = widget.controller!;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _removeOverlay();
    _focusNode.removeListener(_onFocusChange);
    if (widget.controller == null) _controller.dispose();
    if (widget.focusNode == null) _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted && !_focusNode.hasFocus) _removeOverlay();
      });
    }
  }

  void _onTextChanged(String raw) {
    // Trava de Seleção: Não dispara busca se for preenchimento automático
    if (_isSelecting) return;

    if (_isValid) {
      setState(() => _isValid = false);
    }

    _debounce?.cancel();
    final query = raw.trim();

    // Zerar Lista: Proibido mostrar resíduos
    _removeOverlay();
    setState(() {
      _suggestions = [];
      _showOverlay = false;
    });

    if (query.length < 3) {
      _lastQuery = '';
      return;
    }

    // Debounce obrigatório de 350ms
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _triggerSearch(query);
    });
    // Callback externo
    widget.onChanged?.call(raw);
  }

  void _triggerSearch(String query) {
    // Trava de Identidade: Se for igual a última query validada, cancela
    if (query == _lastQuery && _suggestions.isNotEmpty) return;
    _performSearch(query);
  }

  Future<void> _performSearch(String query) async {
    if (!mounted || _isSelecting) return;

    // Feedback: Mostrar o loading antes de buscar
    setState(() {
      _suggestions = [];
      _isLoading = true;
      _showOverlay = true;
    });
    _renderOverlay();

    try {
      // Busca Paralela OBRIGATÓRIA
      final results = await Future.wait<List<PlaceResult>>([
        _searchSupabase(query),
        _searchMapbox(query),
      ]);

      if (!mounted || _controller.text.trim() != query) return;

      final dbList = results[0];
      final apiList = results[1];

      final merged = <PlaceResult>[];
      final seen = <String>{};

      void addUnique(PlaceResult r) {
        final key = r.placeName.toLowerCase().trim();
        if (!seen.contains(key)) {
          seen.add(key);
          merged.add(r);
        }
      }

      // Prioridade: Mapbox (resultados de rua reais) se o BD não tiver match exato
      // 1. Matches Exatos do Banco
      final queryLower = query.toLowerCase();
      final exactDbMatches = dbList
          .where((r) => r.placeName.toLowerCase() == queryLower)
          .toList();

      // 2. Todos do Mapbox
      // 3. Demais opções do BD
      final otherDbMatches = dbList
          .where((r) => r.placeName.toLowerCase() != queryLower)
          .toList();

      exactDbMatches.forEach(addUnique);
      apiList.forEach(addUnique);
      otherDbMatches.forEach(addUnique);

      _lastQuery = query;

      setState(() {
        _suggestions = merged.take(7).toList();
        _isLoading = false;
        _showOverlay = _suggestions.isNotEmpty;
      });

      if (_showOverlay) {
        _renderOverlay();
      } else {
        _removeOverlay();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _showOverlay = false;
        });
        _removeOverlay();
      }
    }
  }

  Future<List<PlaceResult>> _searchSupabase(String query) async {
    try {
      // Sanitize the query to avoid breaking the .or() syntax or injecting wildcards
      final sanitizedQuery = query.replaceAll(',', ' ').replaceAll('%', '').trim();
      final response = await Supabase.instance.client
          .from('rides')
          .select('pickup_address, delivery_address, pickup_lat, pickup_lng')
          .or('pickup_address.ilike.$sanitizedQuery%,delivery_address.ilike.$sanitizedQuery%')
          .limit(10);

      final results = <PlaceResult>[];
      final seen = <String>{};
      final queryLower = query.toLowerCase();

      for (final row in response) {
        final pickup = row['pickup_address']?.toString() ?? '';
        final delivery = row['delivery_address']?.toString() ?? '';

        if (pickup.toLowerCase().startsWith(queryLower)) {
          final key = pickup.toLowerCase().trim();
          if (pickup.isNotEmpty && key.length >= 5 && !seen.contains(key)) {
            seen.add(key);
            final lat = _safeDouble(row['pickup_lat']);
            final lng = _safeDouble(row['pickup_lng']);
            results.add(
              PlaceResult(
                placeName: pickup,
                center: [lng != 0.0 ? lng : 0.0, lat != 0.0 ? lat : 0.0],
                source: 'supabase',
              ),
            );
          }
        }

        if (delivery.toLowerCase().startsWith(queryLower)) {
          final key = delivery.toLowerCase().trim();
          if (delivery.isNotEmpty && key.length >= 5 && !seen.contains(key)) {
            seen.add(key);
            results.add(PlaceResult(placeName: delivery, center: [0.0, 0.0], source: 'supabase'));
          }
        }
      }

      return results;
    } catch (e) {
      // Silencioso, conforme as regras anteriores
      return [];
    }
  }

  Future<List<PlaceResult>> _searchMapbox(String query) async {
    try {
      final encodedQuery = Uri.encodeComponent(query);
      final url =
          'https://api.mapbox.com/geocoding/v5/mapbox.places/$encodedQuery.json?'
          'access_token=$_mapboxToken'
          '&bbox=-48.85,-27.90,-48.35,-27.35'
          '&proximity=-48.62,-27.61'
          '&types=address,place'
          '&language=pt'
          '&limit=5';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode != 200) {
        return [];
      }

      final data = json.decode(response.body) as Map<String, dynamic>;
      final features = (data['features'] as List?) ?? [];

      return features
          .map<PlaceResult>((f) {
            final center = f['center'] as List?;
            final coords = center ?? [];

            final placeName = f['place_name']?.toString() ?? '';

            return PlaceResult(
              placeName: placeName,
              center: [
                coords.isNotEmpty ? (coords[0] as num).toDouble() : 0.0,
                coords.length > 1 ? (coords[1] as num).toDouble() : 0.0
              ],
              source: 'mapbox',
            );
          })
          .where((r) => r.placeName.isNotEmpty)
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> _onSuggestionSelected(PlaceResult result) async {
    // Trava de Seleção ligada: inibe onChange
    _isSelecting = true;

    _controller.value = TextEditingValue(
      text: result.placeName,
      selection: TextSelection.collapsed(offset: result.placeName.length),
    );

    _lastQuery = result.placeName.trim();

    PlaceResult finalResult = result;

    // Se o endereço vier do cache e estiver sem coordenadas, força geocoding (Ordem Final)
    if (result.source == 'supabase' && (result.center[0] == 0 || result.center[1] == 0)) {
      setState(() => _isLoading = true);
      try {
        final mapboxResults = await _searchMapbox(result.placeName);
        if (mapboxResults.isNotEmpty) {
          finalResult = mapboxResults.first;
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }

    _removeOverlay();
    setState(() {
      _showOverlay = false;
      _suggestions = [];
      _isValid = finalResult.center[0] != 0 && finalResult.center[1] != 0;
    });

    widget.onSelected?.call(finalResult);

    // Libera a trava depois que a interface estabilizou
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _isSelecting = false;
    });
  }

  void _renderOverlay() {
    _removeOverlay();
    if (!mounted) return;

    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final size = renderBox.size;
    final overlay = Overlay.of(context);

    _overlayEntry = OverlayEntry(
      builder: (ctx) {
        final theme = Theme.of(context);
        final loading = _isLoading;
        final items = _suggestions;

        return Positioned(
          width: size.width,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: Offset(0, size.height + 4),
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              color: theme.colorScheme.surface,
              shadowColor: Colors.black.withValues(alpha: 0.15),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // LinearProgressIndicator do Mapbox+DB
                  if (loading)
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12),
                      ),
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        color: theme.colorScheme.primary,
                        backgroundColor: theme.colorScheme.primary.withValues(
                          alpha: 0.1,
                        ),
                      ),
                    ),

                  if (items.isEmpty && loading)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: SizedBox(width: 20, height: 20)),
                    )
                  else if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Sem sugestões para esta busca',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.4,
                          ),
                          fontSize: 13,
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (context, index) => Divider(
                          height: 1,
                          color: theme.colorScheme.outlineVariant.withValues(
                            alpha: 0.15,
                          ),
                        ),
                        itemBuilder: (context, index) {
                          final s = items[index];
                          final isLocal = s.source == 'supabase';
                          final hasCoords = s.center[0] != 0 && s.center[1] != 0;

                          return InkWell(
                            onTap: () => _onSuggestionSelected(s),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color:
                                          (isLocal
                                                  ? theme.colorScheme.primary
                                                  : const Color(0xFFDD6B20))
                                              .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      isLocal
                                          ? Icons.history_rounded
                                          : Icons.place_rounded,
                                      size: 16,
                                      color: isLocal
                                          ? theme.colorScheme.primary
                                          : const Color(0xFFDD6B20),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.placeName,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w500,
                                              ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          isLocal ? 'Histórico' : 'Mapbox',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: theme.colorScheme.onSurface
                                                .withValues(alpha: 0.3),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (hasCoords)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(
                                          0xFF38A169,
                                        ).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.gps_fixed_rounded,
                                            size: 12,
                                            color: Color(0xFF38A169),
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'GPS',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF38A169),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  static double _safeDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: TextFormField(
        controller: _controller,
        focusNode: _focusNode,
        decoration:
            widget.decoration ??
            InputDecoration(
              hintText: widget.hintText,
              prefixIcon: Icon(widget.icon, size: 20),
              suffixIcon: _isLoading
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                  : (_isValid
                      ? const Icon(
                        Icons.location_on_rounded,
                        color: Colors.green,
                        size: 20,
                      )
                      : const Icon(
                        Icons.location_off_rounded,
                        color: Colors.red,
                        size: 20,
                      )),
              filled: true,
              fillColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Theme.of(
                    context,
                  ).colorScheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 1.5,
                ),
              ),
              errorStyle: const TextStyle(fontSize: 11, height: 0.8),
            ),
        textInputAction: TextInputAction.next,
        validator: widget.validator,
        onChanged: _onTextChanged,
        onEditingComplete: () {
          _removeOverlay();
          widget.onEditingComplete?.call();
        },
      ),
    );
  }
}
