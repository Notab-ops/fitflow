import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../data/activity_session.dart';
import '../data/session_repository.dart';
import '../widgets/glass_card.dart';
import '../widgets/metric_tile.dart';
import '../widgets/route_preview.dart';
import 'session_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  final _repo = SessionRepository.instance;
  late Future<List<ActivitySession>> _future = _repo.loadAll();

  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _repo.addListener(_reload);
    _future.then((_) { if (mounted) _enter.forward(); });
  }

  void _reload() {
    setState(() => _future = _repo.loadAll());
    _enter.forward(from: 0);
  }

  @override
  void dispose() {
    _repo.removeListener(_reload);
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: AmbientBackground(
        child: SafeArea(
          child: FutureBuilder<List<ActivitySession>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.lime),
                );
              }

              final sessions =
              (snapshot.data ?? const <ActivitySession>[]).reversed.toList();

              return LayoutBuilder(builder: (context, c) {
                final wide = c.maxWidth >= 720;
                return wide ? _buildWide(sessions) : _buildNarrow(sessions);
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _buildWide(List<ActivitySession> sessions) {
    var i = 0;
    Widget s(Widget child) =>
        StaggerItem(animation: _enter, index: i++, child: child);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(children: [_totals(sessions, s)]),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: sessions.isEmpty
                ? Center(child: s(const _EmptyState()))
                : GridView.builder(
              gridDelegate:
              const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 320,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.15,
              ),
              itemCount: sessions.length,
              itemBuilder: (_, idx) => s(_SessionCard(
                session: sessions[idx],
                onTap: () => _openDetail(sessions[idx]),
              )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNarrow(List<ActivitySession> sessions) {
    var i = 0;
    Widget s(Widget child) =>
        StaggerItem(animation: _enter, index: i++, child: child);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        s(_totals(sessions, (w) => w)),
        const SizedBox(height: 18),
        if (sessions.isEmpty) s(const _EmptyState()),
        for (final session in sessions) ...[
          s(_SessionCard(
            session: session,
            onTap: () => _openDetail(session),
          )),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _totals(
      List<ActivitySession> sessions,
      Widget Function(Widget) s,
      ) {
    final totalSteps = sessions.fold<int>(0, (sum, e) => sum + e.steps);
    final totalKm =
        sessions.fold<double>(0, (sum, e) => sum + e.distanceMeters) / 1000;

    return Row(
      children: [
        Expanded(
          child: SurfaceCard(
            tint: AppColors.lime,
            child: _Total(
              label: 'Pasos totales',
              value: totalSteps.toDouble(),
              format: (v) => v.round().toString(),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: SurfaceCard(
            tint: AppColors.cyan,
            child: _Total(
              label: 'Km totales',
              value: totalKm,
              format: (v) => v.toStringAsFixed(1),
            ),
          ),
        ),
      ],
    );
  }

  void _openDetail(ActivitySession s) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SessionDetailScreen(session: s),
    ));
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, required this.format});
  final String label;
  final double value;
  final String Function(double) format;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: AppText.eyebrow),
        const SizedBox(height: 10),
        AnimatedNumber(
          value: value,
          format: format,
          style: AppText.numeric.copyWith(fontSize: 28),
        ),
      ],
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session, required this.onTap});
  final ActivitySession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      tint: AppColors.violet,
      radius: 22,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _formatDate(session.startedAt),
                  style: AppText.body
                      .copyWith(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 70,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                color: AppColors.surface,
                child: RoutePreview(route: session.route, color: AppColors.lime),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Stat(label: 'Pasos', value: '${session.steps}'),
              _Stat(
                label: 'Distancia',
                value: '${(session.distanceMeters / 1000).toStringAsFixed(2)} km',
              ),
              _Stat(
                label: 'Duración',
                value: _formatDuration(session.durationSeconds),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: AppText.title.copyWith(fontSize: 15)),
        const SizedBox(height: 2),
        Text(label.toUpperCase(), style: AppText.eyebrow.copyWith(fontSize: 9)),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      tint: AppColors.lime,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.directions_run_rounded,
              size: 48, color: AppColors.lime),
          const SizedBox(height: 16),
          Text(
            'Tu primer entrenamiento aparecerá aquí',
            textAlign: TextAlign.center,
            style: AppText.title.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 6),
          Text(
            'Inicia una sesión desde el panel para empezar tu historial.',
            textAlign: TextAlign.center,
            style: AppText.body,
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} · '
      '${two(d.hour)}:${two(d.minute)}';
}

String _formatDuration(int s) {
  final m = s ~/ 60;
  final sec = s % 60;
  return '${m}m ${sec.toString().padLeft(2, '0')}s';
}