import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../data/activity_session.dart';
import '../data/session_repository.dart';
import '../services/location_service.dart';
import '../services/motion_service.dart';

class TrackingController extends ChangeNotifier {
  TrackingController({SessionRepository? repository})
      : _repository = repository ?? SessionRepository.instance {
    _motion = MotionService(
      onStepsDelta: (delta) { steps += delta; _touch(); },
      onMotion: _onMotion,
      onRotation: (rate) { rotationDegPerSec = rate; _touch(); },
      onStatus: (status) { sensors = status; notifyListeners(); },
    );
  }

  final SessionRepository _repository;
  final LocationService _location = LocationService();
  late final MotionService _motion;

  bool tracking = false;
  bool _suspended = false;
  int steps = 0;
  double intensity = 0;
  double pitchDeg = 0;
  double rollDeg = 0;
  double rotationDegPerSec = 0;
  double distanceMeters = 0;
  double speedMs = 0;
  double maxSpeedMs = 0;
  int elapsedSeconds = 0;
  String? locationError;
  LatLng? currentPosition;
  SensorStatus sensors = SensorStatus();
  final List<LatLng> route = [];
  final List<double> intensityHistory = [];
  final List<int> splits = [];

  DateTime? _startedAt;
  Timer? _ticker;
  double _intensitySum = 0;
  int _intensityCount = 0;
  DateTime _lastNotify = DateTime.fromMillisecondsSinceEpoch(0);
  int _splitBaseSeconds = 0;
  double _splitBaseMeters = 0;

  void _touch() {
    final now = DateTime.now();
    if (now.difference(_lastNotify).inMilliseconds < 100) return;
    _lastNotify = now;
    notifyListeners();
  }

  void _onMotion(double i, double pitch, double roll) {
    intensity = i;
    pitchDeg = pitch;
    rollDeg = roll;
    _intensitySum += i;
    _intensityCount++;
    if (_intensityCount % 8 == 0) {
      intensityHistory.add(i);
      if (intensityHistory.length > 60) intensityHistory.removeAt(0);
    }
    _touch();
  }

  void _onPosition(Position p) {
    final point = LatLng(p.latitude, p.longitude);
    currentPosition = point;
    speedMs = math.max(0.0, p.speed);
    if (speedMs > maxSpeedMs) maxSpeedMs = speedMs;

    if (route.isEmpty) {
      route.add(point);
    } else {
      final last = route.last;
      final d = Geolocator.distanceBetween(
        last.latitude, last.longitude, p.latitude, p.longitude,
      );
      if (d >= 2) {
        distanceMeters += d;
        route.add(point);

        // Splits: registra el tiempo por cada km cruzado.
        if (distanceMeters - _splitBaseMeters >= 1000) {
          splits.add(elapsedSeconds - _splitBaseSeconds);
          _splitBaseSeconds = elapsedSeconds;
          _splitBaseMeters = distanceMeters;
        }
      }
    }
    locationError = null;
    _touch();
  }

  Future<void> start() async {
    if (tracking) return;
    _resetSession();
    tracking = true;
    _startedAt = DateTime.now();
    _startListeners();

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_startedAt != null) {
        elapsedSeconds = DateTime.now().difference(_startedAt!).inSeconds;
      }
      notifyListeners();
    });
    notifyListeners();
  }

  Future<ActivitySession?> stop() async {
    if (!tracking) return null;
    tracking = false;
    _suspended = false;
    _ticker?.cancel();
    _ticker = null;
    _stopListeners();

    ActivitySession? session;
    if (steps > 0 || route.length > 1) {
      session = ActivitySession(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        startedAt: _startedAt ?? DateTime.now(),
        steps: steps,
        distanceMeters: distanceMeters,
        durationSeconds: elapsedSeconds,
        avgIntensity: _intensityCount == 0 ? 0 : _intensitySum / _intensityCount,
        route: List.of(route),
        splits: List.of(splits),
        maxSpeedMs: maxSpeedMs,
      );
      await _repository.save(session);
    }
    notifyListeners();
    return session;
  }

  void onAppPaused() {
    if (!tracking || _suspended) return;
    _suspended = true;
    _stopListeners();
  }

  void onAppResumed() {
    if (!tracking || !_suspended) return;
    _suspended = false;
    _startListeners();
  }

  void _startListeners() {
    _motion.start();
    _location.start(_onPosition, () {
      locationError = 'GPS no disponible. Revisa la ubicación del dispositivo.';
      notifyListeners();
    });
  }

  void _stopListeners() {
    _motion.stop();
    _location.stop();
  }

  void _resetSession() {
    steps = 0;
    distanceMeters = 0;
    speedMs = 0;
    maxSpeedMs = 0;
    elapsedSeconds = 0;
    route.clear();
    intensityHistory.clear();
    splits.clear();
    _intensitySum = 0;
    _intensityCount = 0;
    _splitBaseSeconds = 0;
    _splitBaseMeters = 0;
    currentPosition = null;
    locationError = null;
    _suspended = false;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stopListeners();
    super.dispose();
  }
}