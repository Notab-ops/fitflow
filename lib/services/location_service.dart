import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// RF-05 / Sistema GPS: flujo de coordenadas en tiempo real.
class LocationService {
  StreamSubscription<Position>? _sub;

  Future<bool> isServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return false;
    }
  }

  void start(
    void Function(Position position) onPosition,
    void Function() onError,
  ) {
    stop();
    _sub = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 3,
      ),
    ).listen(
      onPosition,
      onError: (_) => onError(),
      cancelOnError: false,
    );
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }
}
