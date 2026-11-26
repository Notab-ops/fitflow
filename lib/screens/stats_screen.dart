import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../data/activity_session.dart';
import '../data/session_repository.dart';
import '../widgets/glass_card.dart';
import '../widgets/metric_tile.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen>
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
      appBar: AppBar(title: const Text('Estadísticas')),
      body: AmbientBackground(
        child: SafeArea(
          child: FutureBuilder<List<ActivitySession>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.lime),
                );
              }
              final sessions = snap.data ?? const <ActivitySession>[];
              return LayoutBuilder(builder: (context, c) {
                final wide = c.maxWidth >= 720;
                var i = 0;
                Widget s(Widget child) =>
                    StaggerItem(animation: _enter, index: i++, child: child);

                final content = [
                  s(_records(sessions)),
                  const SizedBox(height: 14),
                  s(_weeklyChart(sessions)),
                  const SizedBox(height: 14),
                  s(_achievements(sessions)),
                ];

                if (wide) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(children: [
                            content[0], content[1], content[3], content[4],
                          ]),
                        ),
                        const SizedBox(width: 20),
                        Expanded(child: Column(children: [content[2]])),
                      ],
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: content,
                );
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _records(List<ActivitySession> sessions) {
    int? fastestKm;
    ActivitySession? longest;
    ActivitySession? mostSteps;
    ActivitySession? longestTime;
    for (final s in sessions) {
      for (final sp in s.splits) {
        if (fastestKm == null || sp < fastestKm) fastestKm = sp;
      }
      if (longest == null || s.distanceMeters > longest.distanceMeters) {
        longest = s;
      }
      if (mostSteps == null || s.steps > mostSteps.steps) mostSteps = s;
      if (longestTime == null ||
          s.durationSeconds > longestTime.durationSeconds) {
        longestTime = s;
      }
    }

    return GlassCard(
      tint: AppColors.lime,
      radius: 26,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.emoji_events_rounded,
                size: 18, color: AppColors.amber),
            const SizedBox(width: 8),
            const Text('RÉCORDS PERSONALES', style: AppText.eyebrow),
          ]),
          const SizedBox(height: 14),
          _recordRow('Kilómetro más rápido',
              fastestKm == null
                  ? '—'
                  : '${fastestKm ~/ 60}:${(fastestKm % 60).toString().padLeft(2, '0')} /km'),
          _recordRow('Mayor distancia',
              longest == null
                  ? '—'
                  : '${(longest.distanceMeters / 1000).toStringAsFixed(2)} km'),
          _recordRow('Más pasos',
              mostSteps == null ? '—' : '${mostSteps.steps} pasos'),
          _recordRow('Sesión más larga',
              longestTime == null
                  ? '—'
                  : _fmt(longestTime.durationSeconds)),
        ],
      ),
    );
  }

  Widget _recordRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: AppText.body.copyWith(color: AppColors.textSecondary)),
          ),
          Text(value,
              style: AppText.title.copyWith(fontSize: 16, color: AppColors.lime)),
        ],
      ),
    );
  }

  Widget _weeklyChart(List<ActivitySession> sessions) {
    final now = DateTime.now();
    final weeks = List.generate(8, (i) => now.subtract(Duration(days: 7 * i)));
    final totals = <double>[];
    for (final w in weeks) {
      final start = w.subtract(const Duration(days: 6));
      var sum = 0.0;
      for (final s in sessions) {
        if (s.startedAt.isAfter(start) && s.startedAt.isBefore(w)) {
          sum += s.distanceMeters / 1000;
        }
      }
      totals.add(sum);
    }
    final reversed = totals.reversed.toList();
    final maxV = reversed.fold<double>(0.1, (m, v) => v > m ? v : m);

    return GlassCard(
      tint: AppColors.cyan,
      radius: 26,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.bar_chart_rounded, size: 18, color: AppColors.cyan),
            const SizedBox(width: 8),
            const Text('ÚLTIMAS 8 SEMANAS', style: AppText.eyebrow),
          ]),
          const SizedBox(height: 18),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < reversed.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            reversed[i].toStringAsFixed(1),
                            style: AppText.eyebrow.copyWith(fontSize: 9),
                          ),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 700),
                            height: (reversed[i] / maxV) * 90,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  AppColors.cyan,
                                  AppColors.cyan.withValues(alpha: 0.35),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text('S${8 - i}',
                              style: AppText.eyebrow.copyWith(fontSize: 9)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _achievements(List<ActivitySession> sessions) {
    final totalKm =
        sessions.fold<double>(0, (s, e) => s + e.distanceMeters) / 1000;
    final has5k = sessions.any((s) => s.distanceMeters >= 5000);
    final has10k = sessions.any((s) => s.distanceMeters >= 10000);
    final hasMarathon = totalKm >= 42.195;
    final fastest = sessions.expand((s) => s.splits).fold<int?>(
        null, (m, sp) => m == null || sp < m ? sp : m);
    final sub5 = fastest != null && fastest < 300;
    final earlyBird =
    sessions.any((s) => s.startedAt.hour < 7);
    final nightOwl =
    sessions.any((s) => s.startedAt.hour >= 22);

    final badges = <(String, IconData, bool)>[
      ('Primer paso', Icons.flag_rounded, sessions.isNotEmpty),
      ('Club 5K', Icons.directions_run_rounded, has5k),
      ('Club 10K', Icons.trending_up_rounded, has10k),
      ('Maratonista', Icons.emoji_events_rounded, hasMarathon),
      ('Sub-5 /km', Icons.bolt_rounded, sub5),
      ('Madrugador', Icons.wb_twilight_rounded, earlyBird),
      ('Nocturno', Icons.nights_stay_rounded, nightOwl),
    ];

    return GlassCard(
      tint: AppColors.violet,
      radius: 26,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.military_tech_rounded,
                size: 18, color: AppColors.violet),
            const SizedBox(width: 8),
            const Text('LOGROS', style: AppText.eyebrow),
          ]),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (label, icon, unlocked) in badges)
                _Badge(label: label, icon: icon, unlocked: unlocked),
            ],
          ),
        ],
      ),
    );
  }

  static String _fmt(int s) {
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    return h > 0
        ? '$h:${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}'
        : '$m:${sec.toString().padLeft(2, '0')}';
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label, required this.icon, required this.unlocked,
  });
  final String label;
  final IconData icon;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final c = unlocked ? AppColors.lime : AppColors.textMuted;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: c.withValues(alpha: unlocked ? 0.14 : 0.05),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: c),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                color: c,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }
}