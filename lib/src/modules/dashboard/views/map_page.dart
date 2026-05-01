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
  
  // Centro na Grande Florianópolis
  static const _initialCenter = LatLng(-27.5954, -48.5480);
  static const _initialZoom = 12.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mapboxToken = MapboxConfig.token;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final drivers = widget.controller.drivers.where((d) => d['lat'] != null && d['lng'] != null).toList();

        return FlutterMap(
          mapController: _mapController,
          options: const MapOptions(
            initialCenter: _initialCenter,
            initialZoom: _initialZoom,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/{z}/{x}/{y}?access_token=$mapboxToken',
              additionalOptions: {
                'access_token': mapboxToken,
              },
              userAgentPackageName: 'com.v10.dashboard',
            ),
            MarkerLayer(
              markers: drivers.map((d) {
                final lat = (d['lat'] as num).toDouble();
                final lng = (d['lng'] as num).toDouble();
                final name = '${d['first_name'] ?? ''} ${d['last_name'] ?? ''}'.trim();
                final isCompany = d['is_company_driver'] == true;

                return Marker(
                  point: LatLng(lat, lng),
                  width: 120,
                  height: 60,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4),
                          ],
                        ),
                        child: Text(
                          name,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        Icons.local_shipping_rounded,
                        color: isCompany ? theme.colorScheme.primary : Colors.orange,
                        size: 30,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }
}
