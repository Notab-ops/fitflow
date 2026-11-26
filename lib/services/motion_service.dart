import 'dart:async';
import 'dart:math' as math;

import 'package:pedometer/pedometer.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Estado de cada sensor, para mostrarlo en la UI y aplicar fallbacks (RNF-04).
class SensorStatus {
  bool pedometer = false;
  bool accelerometer = false;
  bool gyroscope = false;
  bool fallbackSteps = false;
}

/// Agrupa podómetro (RF-02), acelerómetro (RF-03) y giroscopio (RF-04).
/// Emite eventos ya procesados y se puede detener por completo (RNF-01).
class MotionService {
  MotionService({
    required this.onStepsDelta,
    required this.onMotion,
    required this.onRotation,
    required this.onStatus,
  });

  final void Function(int delta) onStepsDelta;
  final void Function(double intensity, double pitchDeg, double rollDeg)
      onMotion;
  final void Function(double degPerSec) onRotation;
  final void Function(SensorStatus status) onStatus;

  final SensorStatus status = SensorStatus();

  StreamSubscription<StepCount>? _stepSub;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;
  Timer? _pedometerWatchdog;

  int? _lastCumulative;
  bool _pedometerReady = false;
  bool _stepAbove = false;
  DateTime _lastFallbackStep = DateTime.fromMillisecondsSinceEpoch(0);

  static const _gravity = 9.81;

  void start() {
    _startPedometer();
    _startAccelerometer();
    _startGyroscope();
    onStatus(status);
  }

  void stop() {
    _pedometerWatchdog?.cancel();
    _pedometerWatchdog = null;
    _stepSub?.cancel();
    _stepSub = null;
    _accelSub?.cancel();
    _accelSub = null;
    _gyroSub?.cancel();
    _gyroSub = null;
    _lastCumulative = null;
    _pedometerReady = false;
    _stepAbove = false;
  }

  // ---------- Podómetro ----------

  void _startPedometer() {
    if (status.fallbackSteps) return;
    try {
      _stepSub = Pedometer.stepCountStream.listen(
        _onStepCount,
        onError: (_) => _enableFallbackSteps(),
        cancelOnError: false,
      );
      status.pedometer = true;
      // Si el podómetro nunca emite (equipo sin sensor), activar respaldo.
      _pedometerWatchdog = Timer(const Duration(seconds: 4), () {
        if (!_pedometerReady) _enableFallbackSteps();
      });
    } catch (_) {
      _enableFallbackSteps();
    }
  }

  void _onStepCount(StepCount event) {
    _pedometerReady = true;
    final current = event.steps; // acumulado desde el arranque del equipo
    final last = _lastCumulative;
    _lastCumulative = current;
    if (last == null) return; // primera lectura: línea base
    final delta = current - last;
    if (delta > 0) onStepsDelta(delta);
  }

  void _enableFallbackSteps() {
    if (status.fallbackSteps) return;
    status.fallbackSteps = true;
    status.pedometer = false;
    _stepSub?.cancel();
    _stepSub = null;
    onStatus(status);
  }

  // ---------- Acelerómetro ----------

  void _startAccelerometer() {
    try {
      _accelSub = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        _onAccelerometer,
        onError: (_) {
          status.accelerometer = false;
          onStatus(status);
        },
        cancelOnError: false,
      );
      status.accelerometer = true;
    } catch (_) {
      status.accelerometer = false;
    }
  }

  void _onAccelerometer(AccelerometerEvent e) {
    final magnitude = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);

    // Intensidad: aceleración dinámica (sin la gravedad), normalizada a 0..1.
    final dynamicAccel = (magnitude - _gravity).abs();
    final intensity = (dynamicAccel / 6).clamp(0.0, 1.0);

    // Postura (inclinación) a partir de la dirección de la gravedad.
    final pitch =
        math.atan2(e.y, math.sqrt(e.x * e.x + e.z * e.z)) * 180 / math.pi;
    final roll = math.atan2(e.x, e.z) * 180 / math.pi;

    onMotion(intensity, pitch, roll);

    if (status.fallbackSteps) _detectStepFallback(magnitude);
  }

  /// Respaldo de pasos por detección de picos (RNF-04).
  void _detectStepFallback(double magnitude) {
    final now = DateTime.now();
    if (magnitude > _gravity + 2.5 &&
        !_stepAbove &&
        now.difference(_lastFallbackStep).inMilliseconds > 320) {
      _stepAbove = true;
      _lastFallbackStep = now;
      onStepsDelta(1);
    } else if (magnitude < _gravity + 1) {
      _stepAbove = false;
    }
  }

  // ---------- Giroscopio ----------

  void _startGyroscope() {
    try {
      _gyroSub = gyroscopeEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (e) {
          final rate = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
          onRotation(rate * 180 / math.pi);
        },
        onError: (_) {
          status.gyroscope = false;
          onStatus(status);
        },
        cancelOnError: false,
      );
      status.gyroscope = true;
    } catch (_) {
      status.gyroscope = false;
    }
  }
}
