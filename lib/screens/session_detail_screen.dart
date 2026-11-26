import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/app_theme.dart';
import '../data/activity_session.dart';
import '../data/session_repository.dart';
import '../widgets/glass_card.dart';
import '../widgets/metric_tile.dart';
import 'route_map_screen.dart';

/// Criterio 5 / RF-06: detalle completo (mapa + splits + acciones).
class SessionDetailScreen extends StatelessWidget {
  const SessionDetailScreen({super.key, required this.session});

  final ActivitySession session;

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar entrenamiento'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.coral),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await SessionRepository.instance.delete(session.id);
    if (context.mounted) Navigator.of(context).pop();
  }

  void _share(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('Función "Compartir" próximamente'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entrenamiento'),
        actions: [
          IconButton(
            onPressed: () => _share(context),
            icon: const Icon(Icons.ios_share_rounded),
          ),
          IconButton(
            onPressed: () => _delete(context),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: LayoutBuilder(builder: (context, c) {
            final wide = c.maxWidth >= 720;
            final mapAndStats = _mapAndStats(context, wide);
            final splits = _splits(context);

            if (wide) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: SingleChildScrollView(child: mapAndStats)),
                    const SizedBox(width: 20),
                    Expanded(flex: 2, child: SingleChildScrollView(child: splits)),
                  ],
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [mapAndStats, const SizedBox(height: 14), splits],
            );
          }),
        ),
      ),
    );
  }

  Widget _mapAndStats(BuildContext context, bool wide) {
    final center = session.route.isNotEmpty
        ? session.route.first
        : const LatLng(19.4326, -99.1332);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: SizedBox(
            height: wide ? 340 : 240,
            child: FlutterMap(
              options: MapOptions(initialCenter: center, initialZoom: 15),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.upfim.fitflow',
                  tileBuilder: (context, tile, _) => ColorFiltered(
                    colorFilter: darkMapFilter,
                    child: tile,
                  ),
                ),
                if (session.route.length > 1)
                  PolylineLayer(polylines: [
                    Polyline(
                      points: session.route,
                      strokeWidth: 5,
                      color: AppColors.lime,
                    ),
                  ]),
                MarkerLayer(markers: [
                  if (session.route.isNotEmpty)
                    Marker(
                      point: session.route.first,
                      width: 18,
                      height: 18,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.cyan,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  if (session.route.length > 1)
                    Marker(
                      point: session.route.last,
                      width: 18,
                      height: 18,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.coral,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ]),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('© OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(_formatDate(session.startedAt), style: AppText.body),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _StatTile(
              icon: Icons.straighten_rounded,
              label: 'Distancia',
              value: '${(session.distanceMeters / 1000).toStringAsFixed(2)} km',
              tint: AppColors.cyan,
            ),
            _StatTile(
              icon: Icons.timer_outlined,
              label: 'Duración',
              value: _formatDuration(session.durationSeconds),
              tint: AppColors.amber,
            ),
            _StatTile(
              icon: Icons.directions_walk_rounded,
              label: 'Pasos',
              value: '${session.steps}',
              tint: AppColors.lime,
            ),
            _StatTile(
              icon: Icons.speed_rounded,
              label: 'Vel. promedio',
              value: '${(session.avgSpeedMs * 3.6).toStringAsFixed(1)} km/h',
              tint: AppColors.violet,
            ),
            _StatTile(
              icon: Icons.bolt_rounded,
              label: 'Vel. máxima',
              value: '${(session.maxSpeedMs * 3.6).toStringAsFixed(1)} km/h',
              tint: AppColors.coral,
            ),
            _StatTile(
              icon: Icons.local_fire_department_rounded,
              label: 'Intensidad media',
              value: '${(session.avgIntensity * 100).toStringAsFixed(0)}%',
              tint: AppColors.coral,
            ),
          ],
        ),
      ],
    );
  }

  Widget _splits(BuildContext context) {
    return GlassCard(
      tint: AppColors.violet,
      radius: 26,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timeline_rounded,
                  size: 18, color: AppColors.violet),
              const SizedBox(width: 8),
              const Text('SPLITS POR KM', style: AppText.eyebrow),
            ],
          ),
          const SizedBox(height: 14),
          if (session.splits.isEmpty)
            Text(
              'Sin splits (recorrido menor a 1 km)',
              style: AppText.body.copyWith(color: AppColors.textMuted),
            )
          else
            for (var i = 0; i < session.splits.length; i++)
              _SplitRow(km: i + 1, seconds: session.splits[i]),
        ],
      ),
    );
  }

  static String _formatDuration(int s) {
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    return h > 0
        ? '$h:${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}'
        : '$m:${sec.toString().padLeft(2, '0')}';
  }

  static String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} · '
        '${two(d.hour)}:${two(d.minute)}';
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: SurfaceCard(
        tint: tint,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: tint),
            const SizedBox(height: 8),
            Text(value,
                style: AppText.numeric.copyWith(fontSize: 18),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(label.toUpperCase(),
                style: AppText.eyebrow.copyWith(fontSize: 9)),
          ],
        ),
      ),
    );
  }
}

class _SplitRow extends StatelessWidget {
  const _SplitRow({required this.km, required this.seconds});

  final int km;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final pace = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text('KM $km',
                style: AppText.eyebrow.copyWith(color: AppColors.lime)),
          ),
          Expanded(
            child: AnimatedNumber(
              value: seconds.toDouble(),
              style: AppText.title.copyWith(fontSize: 16),
              format: (_) => '$pace /km',
            ),
          ),
        ],
      ),
    );
  }
}