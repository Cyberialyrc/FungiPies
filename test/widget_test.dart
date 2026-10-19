
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fungipies/main.dart';

void main() {
  testWidgets(
    'FungiPies muestra la pantalla de inicio de sesión',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const FungiPiesApp(),
      );

      expect(
        find.text('FungiPies'),
        findsOneWidget,
      );

      expect(
        find.text('Iniciar sesión'),
        findsOneWidget,
      );

      expect(
        find.byType(TextField),
        findsNWidgets(2),
      );
    },
  );
}
