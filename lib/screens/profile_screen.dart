import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../data/activity_session.dart';
import '../data/auth_store.dart';
import '../data/profile_store.dart';
import '../data/session_repository.dart';
import '../widgets/glass_card.dart';
import '../widgets/metric_tile.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final _repo = SessionRepository.instance;
  final _profile = ProfileStore();

  late Future<List<ActivitySession>> _future = _repo.loadAll();
  String _name = 'Atleta FitFlow';
  int _goal = 10000;

  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void initState() {
    super.initState();
    _repo.addListener(_reload);
    _load();
  }

  Future<void> _load() async {
    final n = await _profile.name();
    final g = await _profile.dailyGoal();
    if (mounted) setState(() { _name = n; _goal = g; });
  }

  void _reload() => setState(() => _future = _repo.loadAll());

  @override
  void dispose() {
    _repo.removeListener(_reload);
    _enter.dispose();
    super.dispose();
  }

  Future<void> _editName() async {
    final c = TextEditingController(text: _name);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tu nombre'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Atleta FitFlow'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      await _profile.setName(result);
      await _load();
    }
  }

  Future<void> _editGoal() async {
    final options = [5000, 7500, 10000, 12500, 15000, 20000];
    final result = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Meta diaria de pasos', style: AppText.title),
            ),
            for (final o in options)
              ListTile(
                title: Text('${o.toString()} pasos'),
                trailing: o == _goal
                    ? const Icon(Icons.check_rounded, color: AppColors.lime)
                    : null,
                onTap: () => Navigator.pop(ctx, o),
              ),
          ],
        ),
      ),
    );
    if (result != null) {
      await _profile.setDailyGoal(result);
      await _load();
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text(
            'Tus entrenamientos seguirán guardados en este dispositivo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await AuthStore().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (r) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: AmbientBackground(
        child: SafeArea(
          child: FutureBuilder<List<ActivitySession>>(
            future: _future,
            builder: (context, snap) {
              final sessions = snap.data ?? const <ActivitySession>[];
              final totalKm =
                  sessions.fold<double>(0, (s, e) => s + e.distanceMeters) / 1000;
              final totalSteps =
              sessions.fold<int>(0, (s, e) => s + e.steps);
              final totalSeconds =
              sessions.fold<int>(0, (s, e) => s + e.durationSeconds);

              var i = 0;
              Widget s(Widget child) =>
                  StaggerItem(animation: _enter, index: i++, child: child);

              return LayoutBuilder(builder: (context, c) {
                final wide = c.maxWidth >= 720;

                final header = s(_ProfileHeader(
                  name: _name,
                  onEdit: _editName,
                ));
                final statsRow = s(Row(children: [
                  Expanded(
                    child: SurfaceCard(
                      tint: AppColors.cyan,
                      child: _ProfileTotal(
                        icon: Icons.straighten_rounded,
                        label: 'Km totales',
                        value: totalKm,
                        format: (v) => v.toStringAsFixed(1),
                        tint: AppColors.cyan,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SurfaceCard(
                      tint: AppColors.lime,
                      child: _ProfileTotal(
                        icon: Icons.directions_walk_rounded,
                        label: 'Pasos',
                        value: totalSteps.toDouble(),
                        format: (v) => v.round().toString(),
                        tint: AppColors.lime,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SurfaceCard(
                      tint: AppColors.amber,
                      child: _ProfileTotal(
                        icon: Icons.timer_outlined,
                        label: 'Horas',
                        value: totalSeconds / 3600,
                        format: (v) => v.toStringAsFixed(1),
                        tint: AppColors.amber,
                      ),
                    ),
                  ),
                ]));
                final sessionsCount = s(SurfaceCard(
                  tint: AppColors.violet,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ENTRENAMIENTOS', style: AppText.eyebrow),
                      const SizedBox(height: 8),
                      AnimatedNumber(
                        value: sessions.length.toDouble(),
                        style: AppText.numeric.copyWith(fontSize: 32),
                      ),
                    ],
                  ),
                ));
                final settings = s(SurfaceCard(
                  tint: AppColors.lime,
                  child: Column(
                    children: [
                      _SettingTile(
                        icon: Icons.flag_rounded,
                        title: 'Meta diaria',
                        subtitle: '$_goal pasos',
                        onTap: _editGoal,
                      ),
                      const Divider(color: AppColors.outline, height: 24),
                      _SettingTile(
                        icon: Icons.person_outline_rounded,
                        title: 'Editar nombre',
                        subtitle: _name,
                        onTap: _editName,
                      ),
                      const Divider(color: AppColors.outline, height: 24),
                      _SettingTile(
                        icon: Icons.logout_rounded,
                        title: 'Cerrar sesión',
                        subtitle: 'Volver a la pantalla de desbloqueo',
                        tint: AppColors.coral,
                        onTap: _logout,
                      ),
                    ],
                  ),
                ));

                if (wide) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(children: [
                            header,
                            const SizedBox(height: 14),
                            statsRow,
                            const SizedBox(height: 14),
                            sessionsCount,
                          ]),
                        ),
                        const SizedBox(width: 20),
                        Expanded(child: Column(children: [settings])),
                      ],
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    header,
                    const SizedBox(height: 14),
                    statsRow,
                    const SizedBox(height: 14),
                    sessionsCount,
                    const SizedBox(height: 14),
                    settings,
                  ],
                );
              });
            },
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.name, required this.onEdit});
  final String name;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    return GlassCard(
      tint: AppColors.lime,
      radius: 28,
      padding: const EdgeInsets.all(20),
      onTap: onEdit,
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: AppGradients.energy),
            ),
            child: Text(initials.isEmpty ? '?' : initials,
                style: AppText.numeric.copyWith(
                  fontSize: 24, color: AppColors.background,
                )),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: AppText.title.copyWith(fontSize: 20),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text('Atleta FitFlow', style: AppText.body),
              ],
            ),
          ),
          const Icon(Icons.edit_rounded, size: 18, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _ProfileTotal extends StatelessWidget {
  const _ProfileTotal({
    required this.icon, required this.label, required this.value,
    required this.format, required this.tint,
  });
  final IconData icon;
  final String label;
  final double value;
  final String Function(double) format;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: tint, size: 18),
        const SizedBox(height: 8),
        AnimatedNumber(
          value: value,
          format: format,
          style: AppText.numeric.copyWith(fontSize: 22),
        ),
        const SizedBox(height: 2),
        Text(label.toUpperCase(),
            style: AppText.eyebrow.copyWith(fontSize: 9)),
      ],
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon, required this.title, required this.subtitle,
    required this.onTap, this.tint = AppColors.lime,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tint.withValues(alpha: 0.15),
              ),
              child: Icon(icon, color: tint, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.title.copyWith(fontSize: 15)),
                  Text(subtitle,
                      style: AppText.body.copyWith(fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 18),
          ],
        ),
      ),
    );
  }
}