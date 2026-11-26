import 'package:local_auth/local_auth.dart';

enum BiometricOutcome { success, failed, unavailable, notEnrolled, error }

/// RF-01 / Sensor 1: autenticación con huella antes de entrar al perfil.
class BiometricService {
  BiometricService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  /// Detalle técnico del último error, para diagnosticar en el dispositivo.
  String? lastErrorDetail;

  Future<BiometricOutcome> authenticate() async {
    lastErrorDetail = null;
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return BiometricOutcome.unavailable;

      final enrolled = await _auth.getAvailableBiometrics();
      if (enrolled.isEmpty) return BiometricOutcome.notEnrolled;

      final ok = await _auth.authenticate(
        localizedReason: 'Escanea tu huella para entrar a FitFlow',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
      return ok ? BiometricOutcome.success : BiometricOutcome.failed;
    } catch (e) {
      lastErrorDetail = e.toString();
      return BiometricOutcome.error;
    }
  }
}
