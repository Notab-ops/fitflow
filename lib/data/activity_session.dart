import 'package:latlong2/latlong.dart';

class ActivitySession {
  const ActivitySession({
    required this.id,
    required this.startedAt,
    required this.steps,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.avgIntensity,
    required this.route,
    this.splits = const [],
    this.maxSpeedMs = 0,
  });

  final String id;
  final DateTime startedAt;
  final int steps;
  final double distanceMeters;
  final int durationSeconds;
  final double avgIntensity;
  final List<LatLng> route;
  final List<int> splits;     // segundos por cada km
  final double maxSpeedMs;

  double get avgSpeedMs =>
      durationSeconds == 0 ? 0 : distanceMeters / durationSeconds;

  Map<String, dynamic> toJson() => {
    'id': id,
    'startedAt': startedAt.toIso8601String(),
    'steps': steps,
    'distanceMeters': distanceMeters,
    'durationSeconds': durationSeconds,
    'avgIntensity': avgIntensity,
    'route': route.map((p) => [p.latitude, p.longitude]).toList(),
    'splits': splits,
    'maxSpeedMs': maxSpeedMs,
  };

  factory ActivitySession.fromJson(Map<String, dynamic> json) {
    return ActivitySession(
      id: json['id'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      steps: (json['steps'] as num).toInt(),
      distanceMeters: (json['distanceMeters'] as num).toDouble(),
      durationSeconds: (json['durationSeconds'] as num).toInt(),
      avgIntensity: (json['avgIntensity'] as num).toDouble(),
      route: (json['route'] as List).map((point) {
        final c = point as List;
        return LatLng((c[0] as num).toDouble(), (c[1] as num).toDouble());
      }).toList(),
      splits: (json['splits'] as List?)?.map((e) => (e as num).toInt()).toList() ?? const [],
      maxSpeedMs: (json['maxSpeedMs'] as num?)?.toDouble() ?? 0,
    );
  }
}