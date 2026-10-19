
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class ResultadoNumericoIA {
  final List<double> puntuaciones;

  const ResultadoNumericoIA({
    required this.puntuaciones,
  });

  int get indiceMayorPuntuacion {
    int indice = 0;

    for (int i = 1; i < puntuaciones.length; i++) {
      if (puntuaciones[i] > puntuaciones[indice]) {
        indice = i;
      }
    }

    return indice;
  }
}

class AnalisisIAService {
  static const String rutaModelo =
      'assets/models/modelo_hongos_fp16.tflite';

  Future<ResultadoNumericoIA> analizarFotografia(
    Uint8List bytesFotografia,
  ) async {
    Interpreter? interprete;

    try {
      // 1. Decodificar la fotografía.
      final imagen = img.decodeImage(bytesFotografia);

      if (imagen == null) {
        throw Exception('No se pudo interpretar la fotografía.');
      }

      // 2. Corregir orientación EXIF y ajustar a 224 x 224.
      final imagenOrientada = img.bakeOrientation(imagen);

      final imagenRedimensionada = img.copyResize(
        imagenOrientada,
        width: 224,
        height: 224,
        interpolation: img.Interpolation.linear,
      );

      // 3. Preparar los valores RGB como float32.
      //
      // IMPORTANTE:
      // Se conservan los valores RGB entre 0 y 255.
      // Debemos confirmar el preprocesamiento del entrenamiento
      // antes de interpretar clínicamente las predicciones.
      final entrada = List.generate(
        1,
        (_) => List.generate(
          224,
          (y) => List.generate(
            224,
            (x) {
              final pixel = imagenRedimensionada.getPixel(x, y);

              return <double>[
                pixel.r.toDouble(),
                pixel.g.toDouble(),
                pixel.b.toDouble(),
              ];
            },
          ),
        ),
      );

      // 4. Cargar el modelo TensorFlow Lite.
      interprete = await Interpreter.fromAsset(rutaModelo);

      // 5. Preparar la salida [1, 3].
      final salida = <List<double>>[
        <double>[0.0, 0.0, 0.0],
      ];

      // 6. Ejecutar la inferencia real.
      interprete.run(entrada, salida);

      final puntuaciones = List<double>.from(salida[0]);

      if (puntuaciones.length != 3 ||
          puntuaciones.any((valor) => !valor.isFinite)) {
        throw Exception('El modelo devolvió valores inválidos.');
      }

      return ResultadoNumericoIA(
        puntuaciones: puntuaciones,
      );
    } catch (error) {
      throw Exception('Error durante el análisis de IA: $error');
    } finally {
      interprete?.close();
    }
  }
}
