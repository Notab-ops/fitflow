import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Fondo animado: tres halos de color que derivan lentamente.
class AmbientBackground extends StatefulWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..repeat();

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: AppColors.background)),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _drift,
            builder: (context, _) {
              final t = _drift.value * 2 * math.pi;
              return Stack(
                children: [
                  _halo(
                    AppColors.lime,
                    360,
                    Alignment(-0.95 + 0.12 * math.sin(t), -0.85 + 0.08 * math.cos(t)),
                    0.14,
                  ),
                  _halo(
                    AppColors.cyan,
                    420,
                    Alignment(1.0 + 0.10 * math.cos(t), 0.55 + 0.10 * math.sin(t)),
                    0.12,
                  ),
                  _halo(
                    AppColors.coral,
                    260,
                    Alignment(0.85 - 0.08 * math.sin(t), -0.25 + 0.08 * math.cos(t)),
                    0.08,
                  ),
                ],
              );
            },
          ),
        ),
        Positioned.fill(child: widget.child),
      ],
    );
  }

  Widget _halo(Color color, double size, Alignment alignment, double opacity) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Vidrio esmerilado. Úsalo sólo en 2–3 puntos focales por pantalla
/// (hero, controles, overlays) para que el blur no pese al renderizar.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.tint = AppColors.lime,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.radius = 28,
  });

  final Widget child;
  final Color tint;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final body = ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: shape,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tint.withValues(alpha: 0.18),
                Colors.white.withValues(alpha: 0.04),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: child,
        ),
      ),
    );
    return onTap == null ? body : Pressable(onTap: onTap, child: body);
  }
}

/// Superficie sólida con degradado sutil: el fondo de la mayoría de tarjetas.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.tint,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.radius = 26,
  });

  final Widget child;
  final Color? tint;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final accent = tint;
    final top = accent == null
        ? AppColors.surfaceHigh
        : Color.alphaBlend(accent.withValues(alpha: 0.14), AppColors.surfaceHigh);

    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, AppColors.surface],
        ),
        border: Border.all(color: AppColors.outline),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
    return onTap == null ? card : Pressable(onTap: onTap, child: card);
  }
}

/// Retroalimentación táctil: la tarjeta se contrae levemente al presionarla.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) {
        _set(false);
        widget.onTap?.call();
      },
      onTapCancel: () => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Entrada escalonada: cada hijo aparece con fade y leve desplazamiento.
/// Usa un único AnimationController de la pantalla (sin Timers).
class StaggerItem extends StatefulWidget {
  const StaggerItem({
    super.key,
    required this.animation,
    required this.index,
    required this.child,
  });

  final Animation<double> animation;
  final int index;
  final Widget child;

  @override
  State<StaggerItem> createState() => _StaggerItemState();
}

class _StaggerItemState extends State<StaggerItem> {
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: widget.animation,
    curve: Interval(_start, _start + 0.4, curve: Curves.easeOutCubic),
  );

  double get _start => (widget.index * 0.07).clamp(0.0, 0.6).toDouble();

  @override
  void dispose() {
    _curve.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(_curve),
        child: widget.child,
      ),
    );
  }
}
