import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Criterio 6 / RNF-02: explica el motivo ANTES de pedir cada permiso
/// en tiempo de ejecución.
class PermissionService {
  Future<bool> requestTrackingPermissions(BuildContext context) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Permisos para tu entrenamiento'),
        content: const Text(
          'FitFlow usa el podómetro para contar tus pasos y el GPS para '
          'trazar tu ruta. Tus datos se guardan solo en tu dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ahora no'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Permitir'),
          ),
        ],
      ),
    );
    if (proceed != true) return false;

    final activity = await Permission.activityRecognition.request();
    final location = await Permission.locationWhenInUse.request();

    return (activity.isGranted || activity.isLimited) && location.isGranted;
  }
}
