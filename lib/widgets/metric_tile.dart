import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'glass_card.dart';

/// Número que se anima desde su valor anterior hasta el nuevo.
class AnimatedNumber extends StatelessWidget {
  const AnimatedNumber({
    super.key,
    required this.value,
    required this.style,
    this.format,
    this.unit,
  });

  final double value;
  final TextStyle style;
  final String Function(double)? format;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final fmt = format ?? _defaultFormat;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: fmt(v), style: style),
              if (unit != null)
                TextSpan(
                  text: ' $unit',
                  style: AppText.body.copyWith(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _defaultFormat(double v) => v.round().toString();
}

/// Tarjeta de métrica con icono tintado y número animado.
class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.format,
    this.unit,
    this.tint = AppColors.lime,
    this.big = false,
  });

  final IconData icon;
  final String label;
  final double value;
  final String Function(double)? format;
  final String? unit;
  final Color tint;
  final bool big;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      tint: tint,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tint.withValues(alpha: 0.16),
                ),
                child: Icon(icon, size: 16, color: tint),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.eyebrow,
                ),
              ),
            ],
          ),
          AnimatedNumber(
            value: value,
            format: format,
            unit: unit,
            style: AppText.numeric.copyWith(fontSize: big ? 60 : 28),
          ),
        ],
      ),
    );
  }
}
