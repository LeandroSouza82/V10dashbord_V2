import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../controllers/dashboard_controller.dart';
import '../../../core/constants/mapbox_config.dart';


class MapPage extends StatefulWidget {
  final DashboardController controller;

  const MapPage({super.key, required this.controller});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  bool _hasCentered = false;
  StreamSubscription? _moveSub;
  
  // Centro na Grande Florianópolis
  static const _initialCenter = LatLng(-27.59, -48.54);
  static const _initialZoom = 12.0;

  // Limites da Grande Florianópolis (Bounding Box)
  static final _cameraBounds = LatLngBounds(
    const LatLng(-28.0, -49.0), // SW
    const LatLng(-27.0, -48.0), // NE
  );

  @override
  void initState() {
    super.initState();
    _moveSub = widget.controller.mapMoveStream.listen((LatLng point) {
      if (mounted) {
        _mapController.move(point, 15.0);
      }
    });
  }

  @override
  void dispose() {
    _moveSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mapboxToken = MapboxConfig.token;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final drivers = widget.controller.drivers.where((d) => d.lat != null && d.lng != null).toList();
        final rides = widget.controller.rides.where((r) => r.pickupLat != 0 && r.pickupLng != 0).toList();

        if (rides.isNotEmpty && !_hasCentered) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _mapController.move(LatLng(rides.first.pickupLat, rides.first.pickupLng), 14.0);
              _hasCentered = true;
            }
          });
        }

        return Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _initialCenter,
                initialZoom: _initialZoom,
                cameraConstraint: CameraConstraint.contain(bounds: _cameraBounds),
                minZoom: 10,
                maxZoom: 18,
                onMapReady: () {
                  debugPrint('✅ Mapa Viper Ride Carregado com Sucesso');
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/512/{z}/{x}/{y}@2x?access_token={accessToken}',
                  additionalOptions: {
                    'accessToken': mapboxToken,
                  },
                  tileSize: 512,
                  zoomOffset: -1,
                  userAgentPackageName: 'br.com.appviper.dashboard',
                  maxZoom: 18,
                  errorTileCallback: (tile, error, stackTrace) {
                    debugPrint('❌ MAPBOX ERROR: Verifique as restrições de domínio para appviper.com.br');
                  },
                ),
                MarkerLayer(
                  markers: [
                    // Driver Markers
                    ...drivers.map((d) {
                      final lat = d.lat!;
                      final lng = d.lng!;
                      final name = d.fullName;
                      final isCompany = d.isCompanyDriver;

                      return Marker(
                        point: LatLng(lat, lng),
                        width: 120,
                        height: 60,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: Text(
                                name,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              Icons.local_shipping_rounded,
                              color:
                                  isCompany
                                      ? theme.colorScheme.primary
                                      : Colors.orange,
                              size: 30,
                            ),
                          ],
                        ),
                      );
                    }),

                    // Ride Markers (Destinations)
                    ...rides.map((r) {
                      return Marker(
                        point: LatLng(r.pickupLat, r.pickupLng),
                        width: 40,
                        height: 40,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.location_on_rounded,
                              color: theme.colorScheme.error,
                              size: 36,
                            ),
                            Positioned(
                              top: 6,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  r.serviceType.toLowerCase() == 'coleta'
                                      ? Icons.shopping_bag_rounded
                                      : Icons.local_shipping_rounded,
                                  size: 8,
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ],
            ),
            // Indicador de Carregamento Inicial (Overlay sutil)
            if (!_hasCentered)
              IgnorePointer(
                child: Container(
                  color: Colors.black12,
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
