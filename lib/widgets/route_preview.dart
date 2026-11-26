import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' hide Path; // 👈 LÍNEA CLAVE

import '../core/app_theme.dart';

class RoutePreview extends StatelessWidget {
  const RoutePreview({
    super.key,
    required this.route,
    this.color = AppColors.lime,
    this.showStartEnd = true,
  });

  final List<LatLng> route;
  final Color color;
  final bool showStartEnd;

  @override
  Widget build(BuildContext context) {
    if (route.length < 2) {
      return Center(
        child: Icon(Icons.route_rounded,
            color: AppColors.textMuted.withValues(alpha: 0.5), size: 28),
      );
    }
    return CustomPaint(
      painter: _RoutePreviewPainter(
        route: route, color: color, showStartEnd: showStartEnd,
      ),
    );
  }
}

class _RoutePreviewPainter extends CustomPainter {
  _RoutePreviewPainter({
    required this.route, required this.color, required this.showStartEnd,
  });

  final List<LatLng> route;
  final Color color;
  final bool showStartEnd;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 8.0;
    final w = size.width - pad * 2;
    final h = size.height - pad * 2;
    if (w <= 4 || h <= 4) return;

    double minLat = route.first.latitude, maxLat = minLat;
    double minLng = route.first.longitude, maxLng = minLng;
    for (final p in route) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }

    final latRange = math.max(maxLat - minLat, 1e-6);
    final lngRange = math.max(maxLng - minLng, 1e-6);
    final scale = math.min(w / lngRange, h / latRange);
    final drawW = lngRange * scale;
    final drawH = latRange * scale;
    final ox = pad + (w - drawW) / 2;
    final oy = pad + (h - drawH) / 2;

    Offset project(LatLng p) => Offset(
      ox + (p.longitude - minLng) * scale,
      oy + (maxLat - p.latitude) * scale,
    );

    final path = Path(); // Ahora sí es dart:ui.Path
    for (var i = 0; i < route.length; i++) {
      final o = project(route[i]);
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.9)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    if (showStartEnd) {
      canvas.drawCircle(project(route.first), 4,
          Paint()..color = AppColors.cyan);
      canvas.drawCircle(
        project(route.last), 4,
        Paint()..color = AppColors.coral,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RoutePreviewPainter old) =>
      old.route != route || old.color != color;
}