import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../controllers/tracking_controller.dart';
import '../core/app_theme.dart';
import '../widgets/glass_card.dart';

/// Invierte la luminancia del mapa claro para obtener un mapa oscuro,
/// de modo que la ruta lima y el marcador cian resalten.
/// Público para reutilizarlo en [SessionDetailScreen].
const darkMapFilter = ColorFilter.matrix(<double>[
  -0.2126, -0.7152, -0.0722, 0, 255,
  -0.2126, -0.7152, -0.0722, 0, 255,
  -0.2126, -0.7152, -0.0722, 0, 255,
  0, 0, 0, 1, 0,
]);

/// Criterio 5 / RF-05: mapa interactivo con la ruta recorrida en tiempo real.
class RouteMapScreen extends StatefulWidget {
  const RouteMapScreen({super.key, required this.controller});

  final TrackingController controller;

  @override
  State<RouteMapScreen> createState() => _RouteMapScreenState();
}

class _RouteMapScreenState extends State<RouteMapScreen> {
  final _mapController = MapController();

  static const _fallbackCenter = LatLng(19.4326, -99.1332);

  void _recenter() {
    final point = widget.controller.currentPosition;
    if (point != null) _mapController.move(point, 17);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Ruta en vivo')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.cyan,
        foregroundColor: AppColors.background,
        elevation: 0,
        onPressed: _recenter,
        child: const Icon(Icons.my_location_rounded),
      ),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final c = widget.controller;
          final points = c.route;
          final current = c.currentPosition;
          final center =
              current ?? (points.isNotEmpty ? points.last : _fallbackCenter);

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 16,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.upfim.fitflow',
                    tileBuilder: (context, tileWidget, tile) => ColorFiltered(
                      colorFilter: darkMapFilter,
                      child: tileWidget,
                    ),
                  ),
                  if (points.length > 1)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: points,
                          strokeWidth: 5,
                          color: AppColors.lime,
                        ),
                      ],
                    ),
                  if (current != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: current,
                          width: 28,
                          height: 28,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.cyan,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.textPrimary,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.cyan.withValues(alpha: 0.5),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution('© OpenStreetMap contributors'),
                    ],
                  ),
                ],
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 24,
                child: GlassCard(
                  tint: AppColors.cyan,
                  radius: 28,
                  padding:
                  const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Stat(
                        label: 'Distancia',
                        value: (c.distanceMeters / 1000).toStringAsFixed(2),
                        unit: 'km',
                      ),
                      _Stat(
                        label: 'Velocidad',
                        value: (c.speedMs * 3.6).toStringAsFixed(1),
                        unit: 'km/h',
                      ),
                      _Stat(label: 'Puntos', value: '${points.length}'),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.unit});

  final String label;
  final String value;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          unit == null ? value : '$value $unit',
          style: AppText.numeric.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 4),
        Text(label.toUpperCase(), style: AppText.eyebrow),
      ],
    );
  }
}