
import 'package:flutter/material.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

Future<void> verificarModelo() async {
  Interpreter? interpreter;

  try {
    interpreter = await Interpreter.fromAsset(
      'assets/models/modelo_hongos_fp16.tflite',
    );

    final entrada = interpreter.getInputTensor(0);
    final salida = interpreter.getOutputTensor(0);

    debugPrint('===== MODELO FUNGIPIES =====');
    debugPrint('Entrada - dimensiones: ${entrada.shape}');
    debugPrint('Entrada - tipo: ${entrada.type}');
    debugPrint('Salida - dimensiones: ${salida.shape}');
    debugPrint('Salida - tipo: ${salida.type}');
    debugPrint('===========================');
  } catch (e) {
    debugPrint('ERROR AL CARGAR MODELO: $e');
  } finally {
    interpreter?.close();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await verificarModelo();

  runApp(
    const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('Verificación del modelo FungiPies'),
        ),
      ),
    ),
  );
}
