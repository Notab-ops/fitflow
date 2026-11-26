import 'package:flutter/material.dart';

import '../controllers/tracking_controller.dart';
import '../core/app_theme.dart';
import '../services/motion_service.dart';
import '../services/permission_service.dart';
import '../widgets/activity_chart.dart';
import '../widgets/glass_card.dart';
import '../widgets/metric_tile.dart';
import '../widgets/step_ring.dart';
import 'route_map_screen.dart';

/// Dashboard bento: tarjetas de distintos tamaños con métricas en tiempo real.
/// Responsivo: layout de 2 columnas en pantallas anchas (≥720 px).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _dailyGoal = 10000;

  final _controller = TrackingController();
  final _permissions = PermissionService();

  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// RNF-01: sensores y GPS se liberan al pausar la app.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _controller.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      _controller.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _enter.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleTracking() async {
    if (_controller.tracking) {
      final session = await _controller.stop();
      if (!mounted) return;
      _snack(session == null
          ? 'Sin datos suficientes para guardar'
          : 'Entrenamiento guardado · ${session.steps} pasos');
      return;
    }

    final granted = await _permissions.requestTrackingPermissions(context);
    if (!mounted) return;
    if (!granted) {
      _snack('Sin permisos: pasos y ruta GPS podrían no funcionar');
    }
    await _controller.start();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDuration(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  void _openRouteMap() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => RouteMapScreen(controller: _controller)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              return LayoutBuilder(builder: (context, constraints) {
                final wide = constraints.maxWidth >= 720;
                return wide
                    ? _buildWide(_controller)
                    : _buildNarrow(_controller);
              });
            },
          ),
        ),
      ),
    );
  }

  // ----- Layout móvil (una columna) -----
  Widget _buildNarrow(TrackingController c) {
    var i = 0;
    Widget s(Widget child) =>
        StaggerItem(animation: _enter, index: i++, child: child);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        s(_Header(tracking: c.tracking)),
        const SizedBox(height: 22),
        s(_HeroCard(
          steps: c.steps,
          goal: _dailyGoal,
          distanceKm: c.distanceMeters / 1000,
          elapsed: _formatDuration(c.elapsedSeconds),
        )),
        const SizedBox(height: 14),
        s(Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 150,
                child: MetricTile(
                  icon: Icons.bolt_rounded,
                  label: 'Intensidad',
                  value: c.intensity * 100,
                  unit: '%',
                  tint: AppColors.coral,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 150,
                child: MetricTile(
                  icon: Icons.rotate_right_rounded,
                  label: 'Giro',
                  value: c.rotationDegPerSec,
                  unit: '°/s',
                  tint: AppColors.violet,
                ),
              ),
            ),
          ],
        )),
        const SizedBox(height: 14),
        s(SurfaceCard(
          tint: AppColors.coral,
          child: SizedBox(
            height: 180,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('RITMO DE ACTIVIDAD', style: AppText.eyebrow),
                    const Spacer(),
                    _LiveChip(active: c.tracking),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(child: ActivityChart(values: c.intensityHistory)),
              ],
            ),
          ),
        )),
        const SizedBox(height: 14),
        s(Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 140,
                child: MetricTile(
                  icon: Icons.route_rounded,
                  label: 'Distancia',
                  value: c.distanceMeters / 1000,
                  format: (v) => v.toStringAsFixed(2),
                  unit: 'km',
                  tint: AppColors.cyan,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(
                height: 140,
                child: MetricTile(
                  icon: Icons.timer_outlined,
                  label: 'Tiempo',
                  value: c.elapsedSeconds.toDouble(),
                  format: (v) => _formatDuration(v.round()),
                  tint: AppColors.amber,
                ),
              ),
            ),
          ],
        )),
        const SizedBox(height: 14),
        s(Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 132,
                child: _SensorsCard(
                  status: c.sensors,
                  error: c.locationError,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 132,
                child: _MapCard(
                  points: c.route.length,
                  onTap: _openRouteMap,
                ),
              ),
            ),
          ],
        )),
        const SizedBox(height: 22),
        s(_ControlButton(
          tracking: c.tracking,
          onPressed: _toggleTracking,
        )),
      ],
    );
  }

  // ----- Layout ancho (dos columnas) -----
  Widget _buildWide(TrackingController c) {
    var i = 0;
    Widget s(Widget child) =>
        StaggerItem(animation: _enter, index: i++, child: child);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(children: [
              s(_Header(tracking: c.tracking)),
              const SizedBox(height: 22),
              s(_HeroCard(
                steps: c.steps,
                goal: _dailyGoal,
                distanceKm: c.distanceMeters / 1000,
                elapsed: _formatDuration(c.elapsedSeconds),
              )),
              const SizedBox(height: 22),
              s(_ControlButton(
                tracking: c.tracking,
                onPressed: _toggleTracking,
              )),
            ]),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(children: [
              s(Row(children: [
                Expanded(
                  flex: 3,
                  child: SizedBox(
                    height: 150,
                    child: MetricTile(
                      icon: Icons.bolt_rounded,
                      label: 'Intensidad',
                      value: c.intensity * 100,
                      unit: '%',
                      tint: AppColors.coral,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 150,
                    child: MetricTile(
                      icon: Icons.rotate_right_rounded,
                      label: 'Giro',
                      value: c.rotationDegPerSec,
                      unit: '°/s',
                      tint: AppColors.violet,
                    ),
                  ),
                ),
              ])),
              const SizedBox(height: 14),
              s(SurfaceCard(
                tint: AppColors.coral,
                child: SizedBox(
                  height: 180,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Text('RITMO DE ACTIVIDAD',
                            style: AppText.eyebrow),
                        const Spacer(),
                        _LiveChip(active: c.tracking),
                      ]),
                      const SizedBox(height: 12),
                      Expanded(
                          child: ActivityChart(values: c.intensityHistory)),
                    ],
                  ),
                ),
              )),
              const SizedBox(height: 14),
              s(Row(children: [
                Expanded(
                  child: SizedBox(
                    height: 140,
                    child: MetricTile(
                      icon: Icons.route_rounded,
                      label: 'Distancia',
                      value: c.distanceMeters / 1000,
                      format: (v) => v.toStringAsFixed(2),
                      unit: 'km',
                      tint: AppColors.cyan,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: SizedBox(
                    height: 140,
                    child: MetricTile(
                      icon: Icons.timer_outlined,
                      label: 'Tiempo',
                      value: c.elapsedSeconds.toDouble(),
                      format: (v) => _formatDuration(v.round()),
                      tint: AppColors.amber,
                    ),
                  ),
                ),
              ])),
              const SizedBox(height: 14),
              s(Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: 132,
                      child: _SensorsCard(
                        status: c.sensors,
                        error: c.locationError,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 132,
                      child: _MapCard(
                        points: c.route.length,
                        onTap: _openRouteMap,
                      ),
                    ),
                  ),
                ],
              )),
            ]),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.tracking});

  final bool tracking;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Panel en vivo',
                  style: AppText.title.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Sensores y GPS sincronizados', style: AppText.body),
            ],
          ),
        ),
        _LiveChip(active: tracking),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.steps,
    required this.goal,
    required this.distanceKm,
    required this.elapsed,
  });

  final int steps;
  final int goal;
  final double distanceKm;
  final String elapsed;

  @override
  Widget build(BuildContext context) {
    final percent = ((steps / goal) * 100).clamp(0, 100).round();

    return GlassCard(
      tint: AppColors.lime,
      radius: 32,
      padding: const EdgeInsets.all(22),
      child: Row(
        children: [
          StepRing(steps: steps, goal: goal),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Progreso de hoy',
                    style: AppText.title.copyWith(fontSize: 18)),
                const SizedBox(height: 4),
                Text('$percent% de tu meta', style: AppText.body),
                const SizedBox(height: 18),
                _MiniStat(
                  icon: Icons.route_rounded,
                  label: 'Distancia',
                  value: '${distanceKm.toStringAsFixed(2)} km',
                  tint: AppColors.cyan,
                ),
                const SizedBox(height: 12),
                _MiniStat(
                  icon: Icons.timer_outlined,
                  label: 'Tiempo',
                  value: elapsed,
                  tint: AppColors.amber,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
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
    return Row(
      children: [
        Icon(icon, size: 18, color: tint),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(), style: AppText.eyebrow),
              Text(value, style: AppText.title.copyWith(fontSize: 16)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Indicador "EN VIVO" con pulso mientras hay sesión activa.
class _LiveChip extends StatelessWidget {
  const _LiveChip({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.lime : AppColors.textMuted;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LiveDot(active: active),
          const SizedBox(width: 8),
          Text(
            active ? 'EN VIVO' : 'EN PAUSA',
            style: AppText.eyebrow.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot({required this.active});

  final bool active;

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant _LiveDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.active && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.active ? AppColors.lime : AppColors.textMuted;
    return SizedBox(
      width: 14,
      height: 14,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.active)
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Transform.scale(
                scale: 1 + _c.value * 1.2,
                child: Opacity(
                  opacity: 1 - _c.value,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
            ),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
        ],
      ),
    );
  }
}

/// Criterio 1 / RNF-04: muestra qué sensores están activos o en respaldo.
class _SensorsCard extends StatelessWidget {
  const _SensorsCard({required this.status, this.error});

  final SensorStatus status;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final items = <(String, bool)>[
      (
      status.fallbackSteps ? 'Pasos (respaldo)' : 'Podómetro',
      status.pedometer || status.fallbackSteps,
      ),
      ('Acelerómetro', status.accelerometer),
      ('Giroscopio', status.gyroscope),
    ];

    return SurfaceCard(
      tint: AppColors.violet,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('SENSORES', style: AppText.eyebrow),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, active) in items)
                _Pill(label: label, active: active),
            ],
          ),
          if (error != null)
            Text(
              error!,
              style: AppText.body.copyWith(color: AppColors.coral, fontSize: 11),
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.lime : AppColors.textMuted;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({required this.points, required this.onTap});

  final int points;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      tint: AppColors.cyan,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Icon(Icons.map_outlined, color: AppColors.cyan),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mapa de ruta',
                  style: AppText.title.copyWith(fontSize: 16)),
              Text('$points puntos',
                  style: AppText.body.copyWith(fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({required this.tracking, required this.onPressed});

  final bool tracking;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = tracking ? AppGradients.heat : AppGradients.energy;

    return Pressable(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(colors: colors),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.32),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              tracking ? Icons.stop_rounded : Icons.play_arrow_rounded,
              color: AppColors.background,
            ),
            const SizedBox(width: 8),
            Text(
              tracking ? 'Detener y guardar' : 'Iniciar entrenamiento',
              style: const TextStyle(
                color: AppColors.background,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}