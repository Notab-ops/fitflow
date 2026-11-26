import 'package:flutter_test/flutter_test.dart';
import 'package:fitflow/main.dart';

void main() {
  testWidgets('La pantalla de Login se renderiza correctamente', (WidgetTester tester) async {
    // 1. Construye la app principal (FitFlowApp)
    await tester.pumpWidget(const FitFlowApp());

    // 2. Verifica que el título principal esté en pantalla
    expect(find.text('FitFlow'), findsOneWidget);

    // 3. Verifica que el subtítulo esté presente
    expect(find.text('Entrena con datos reales de tu dispositivo'), findsOneWidget);

    // 4. Verifica que el botón de desbloqueo biométrico se muestre
    expect(find.text('Desbloquear con huella'), findsOneWidget);

    // 5. Verifica el estado inicial del texto del sensor
    expect(find.text('Toca el sensor para desbloquear'), findsOneWidget);
  });
}