import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../data/auth_store.dart';
import '../services/biometric_service.dart';
import '../widgets/glass_card.dart';
import 'main_shell.dart';

/// RF-01: acceso sólo tras validar una huella registrada.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _biometrics = BiometricService();
  final _auth = AuthStore();

  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  bool _busy = false;
  String _status = 'Toca el sensor para desbloquear';

  @override
  void dispose() {
    _enter.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _authenticate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = 'Verificando huella…';
    });

    final outcome = await _biometrics.authenticate();
    if (!mounted) return;
    setState(() => _busy = false);

    switch (outcome) {
      case BiometricOutcome.success:
        setState(() => _status = 'Acceso concedido');
        _snack('Bienvenido a FitFlow', AppColors.lime);
        await _auth.login();
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 600),
            pageBuilder: (_, __, ___) => const MainShell(),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(
              opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
              child: child,
            ),
          ),
        );
      case BiometricOutcome.failed:
        _fail('Huella no reconocida. Intenta de nuevo.');
      case BiometricOutcome.notEnrolled:
        _fail('No hay huellas registradas en este dispositivo.');
      case BiometricOutcome.unavailable:
        _fail('Este dispositivo no tiene sensor biométrico disponible.');
      case BiometricOutcome.error:
      // El detalle técnico va a la consola; el usuario ve un mensaje claro.
        debugPrint(
            'FitFlow biometría: ${_biometrics.lastErrorDetail ?? 'sin detalle'}');
        _fail('No pudimos leer tu huella. Revisa que el sensor esté limpio.');
    }
  }

  void _fail(String message) {
    setState(() => _status = message);
    _snack(message, AppColors.coral);
  }

  void _snack(String message, Color accent) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                const Spacer(),
                StaggerItem(animation: _enter, index: 0, child: const _Brand()),
                const Spacer(),
                StaggerItem(
                  animation: _enter,
                  index: 1,
                  child: GlassCard(
                    tint: AppColors.lime,
                    radius: 32,
                    padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _SensorOrb(
                          pulse: _pulse,
                          busy: _busy,
                          onTap: _authenticate,
                        ),
                        const SizedBox(height: 24),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            _status,
                            key: ValueKey(_status),
                            textAlign: TextAlign.center,
                            style: AppText.body.copyWith(
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _GradientButton(
                          label: 'Desbloquear con huella',
                          icon: Icons.lock_open_rounded,
                          busy: _busy,
                          onTap: _busy ? null : _authenticate,
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                StaggerItem(
                  animation: _enter,
                  index: 2,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.shield_outlined,
                          size: 14, color: AppColors.textMuted),
                      const SizedBox(width: 6),
                      Text(
                        'Tus datos se quedan en tu dispositivo',
                        style: AppText.body.copyWith(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(colors: AppGradients.energy),
            boxShadow: [
              BoxShadow(
                color: AppColors.lime.withValues(alpha: 0.3),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(Icons.bolt_rounded,
              size: 34, color: AppColors.background),
        ),
        const SizedBox(height: 22),
        Text(
          'FitFlow',
          style: AppText.title.copyWith(fontSize: 40, letterSpacing: -1.6),
        ),
        const SizedBox(height: 6),
        Text(
          'Entrena con datos reales de tu dispositivo',
          textAlign: TextAlign.center,
          style: AppText.body,
        ),
      ],
    );
  }
}

/// Orbe de huella con anillos que se expanden en bucle.
class _SensorOrb extends StatelessWidget {
  const _SensorOrb({
    required this.pulse,
    required this.busy,
    required this.onTap,
  });

  final AnimationController pulse;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: pulse,
            builder: (context, _) => Stack(
              alignment: Alignment.center,
              children: [
                _ring((pulse.value) % 1),
                _ring((pulse.value + 0.5) % 1),
              ],
            ),
          ),
          Pressable(
            onTap: onTap,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lime.withValues(alpha: 0.14),
                border: Border.all(
                  color: AppColors.lime.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
              child: busy
                  ? const Padding(
                padding: EdgeInsets.all(34),
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.lime,
                ),
              )
                  : const Icon(Icons.fingerprint,
                  size: 64, color: AppColors.lime),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ring(double t) {
    return Opacity(
      opacity: (1 - t) * 0.5,
      child: Transform.scale(
        scale: 1 + t * 0.45,
        child: Container(
          width: 112,
          height: 112,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.lime, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({
    required this.label,
    required this.icon,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 58,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(colors: AppGradients.energy),
          boxShadow: [
            BoxShadow(
              color: AppColors.lime.withValues(alpha: 0.28),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.background, size: 20),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.background,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}