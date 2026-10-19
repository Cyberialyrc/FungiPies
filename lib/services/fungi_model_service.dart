
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class ResultadoFungi {
  final String clase;
  final double puntuacion;
  final Map<String, double> puntuaciones;

  const ResultadoFungi({
    required this.clase,
    required this.puntuacion,
    required this.puntuaciones,
  });
}

class FungiModelService {
  static const String rutaModelo =
      'assets/models/modelo_hongos_fp16.tflite';

  static const List<String> clases = [
    'Dermatofitos',
    'Levaduras',
    'Otros',
  ];

  Interpreter? _interpreter;

  Future<void> cargarModelo() async {
    if (_interpreter != null) return;

    final interpreter = await Interpreter.fromAsset(rutaModelo);

    final entrada = interpreter.getInputTensor(0);
    final salida = interpreter.getOutputTensor(0);

    if (!listEquals(entrada.shape, [1, 224, 224, 3]) ||
        !listEquals(salida.shape, [1, 3]) ||
        entrada.type != TensorType.float32 ||
        salida.type != TensorType.float32) {
      interpreter.close();
      throw StateError(
        'El modelo no tiene las dimensiones o tipos esperados.',
      );
    }

    _interpreter = interpreter;

    debugPrint('MODELO FUNGIPIES CARGADO');
    debugPrint('Entrada: ${entrada.shape} / ${entrada.type}');
    debugPrint('Salida: ${salida.shape} / ${salida.type}');
  }

  Future<ResultadoFungi> analizarImagen(Uint8List bytes) async {
    await cargarModelo();

    final original = img.decodeImage(bytes);

    if (original == null) {
      throw FormatException('No se pudo decodificar la imagen.');
    }

    // Aplicar orientación EXIF, cuando exista.
    final orientada = img.bakeOrientation(original);

    // Redimensionar con interpolación bilineal.
    final redimensionada = img.copyResize(
      orientada,
      width: 224,
      height: 224,
      interpolation: img.Interpolation.linear,
    );

    // Entrada [1, 224, 224, 3].
    // RGB float32 con valores originales 0-255.
    // NO dividir entre 255.
    final entrada = [
      List.generate(224, (y) {
        return List.generate(224, (x) {
          final pixel = redimensionada.getPixel(x, y);

          return <double>[
            pixel.r.toDouble(),
            pixel.g.toDouble(),
            pixel.b.toDouble(),
          ];
        });
      }),
    ];

    // Salida [1, 3].
    final salida = [
      List<double>.filled(3, 0.0),
    ];

    _interpreter!.run(entrada, salida);

    final valores = salida.first;

    for (final valor in valores) {
      if (!valor.isFinite) {
        throw StateError('El modelo devolvió valores no válidos.');
      }
    }

    var indiceMayor = 0;

    for (var i = 1; i < valores.length; i++) {
      if (valores[i] > valores[indiceMayor]) {
        indiceMayor = i;
      }
    }

    final puntuaciones = <String, double>{};

    for (var i = 0; i < clases.length; i++) {
      puntuaciones[clases[i]] = valores[i];
    }

    debugPrint('Resultado FungiPies: $puntuaciones');

    return ResultadoFungi(
      clase: clases[indiceMayor],
      puntuacion: valores[indiceMayor],
      puntuaciones: puntuaciones,
    );
  }

  void cerrar() {
    _interpreter?.close();
    _interpreter = null;
  }
}
