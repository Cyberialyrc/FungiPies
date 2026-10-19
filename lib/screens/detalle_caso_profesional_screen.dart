import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/analisis_ia_service.dart';
import 'validar_resultado_screen.dart';

class DetalleCasoProfesionalScreen extends StatelessWidget {
  final String casoId;

  const DetalleCasoProfesionalScreen({super.key, required this.casoId});

  static const Color verde = Color(0xFF168B83);

  Future<Uint8List> obtenerFotografia() async {
    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null) {
      throw Exception('Debes iniciar sesión.');
    }

    final token = await usuario.getIdToken(true);

    if (token == null || token.isEmpty) {
      throw Exception('No se pudo obtener el token de Firebase.');
    }

    final respuesta = await Supabase.instance.client.functions.invoke(
      'obtener-foto-caso',

      body: <String, dynamic>{'casoId': casoId},

      headers: {'Authorization': 'Bearer $token'},
    );

    final datos = respuesta.data;

    if (respuesta.status != 200 ||
        datos is! Map ||
        datos['estado'] != 'foto_autorizada' ||
        datos['url'] is! String) {
      throw Exception('No se pudo autorizar la fotografía: $datos');
    }

    final url = datos['url'] as String;

    // La URL firmada es temporal y no se guarda en Firestore.

    final respuestaImagen = await NetworkAssetBundle(Uri.parse(url)).load(url);

    return respuestaImagen.buffer.asUint8List(
      respuestaImagen.offsetInBytes,

      respuestaImagen.lengthInBytes,
    );
  }

  Future<void> ejecutarAnalisisIA(BuildContext context) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Analizando fotografía con IA...')),
      );

      final fotografia = await obtenerFotografia();

      final servicioIA = AnalisisIAService();

      final resultado = await servicioIA.analizarFotografia(fotografia);
      // Nombres de las categorías del modelo.
      // El orden exacto debe verificarse con el entrenamiento.
      const categorias = <String>['Dermatofitos', 'Levaduras', 'Otros'];
      if (!context.mounted) return;

      await showDialog<void>(
        context: context,

        builder: (context) {
          return AlertDialog(
            title: const Text('Resultado del modelo FungiPies'),

            content: Column(
              mainAxisSize: MainAxisSize.min,

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Text('La inferencia se ejecutó correctamente.'),

                const SizedBox(height: 16),

                for (int i = 0; i < resultado.puntuaciones.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              categorias[i],
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${(resultado.puntuaciones[i] * 100).toStringAsFixed(2)} %',
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: resultado.puntuaciones[i].clamp(0.0, 1.0),
                          minHeight: 9,
                          borderRadius: BorderRadius.circular(8),
                          color: verde,
                          backgroundColor: const Color(0xFFDCEBE8),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 12),

                Text(
                  'Categoría con mayor puntuación: '
                  '${categorias[resultado.indiceMayorPuntuacion]}',

                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                const Text(
                  'Resultado técnico preliminar. '
                  'Todavía no constituye un diagnóstico clínico.',

                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),

            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cerrar'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ValidarResultadoScreen(
                        casoId: casoId,
                        puntuaciones: resultado.puntuaciones,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.verified_outlined),
                label: const Text('Validar resultado'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: verde,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo ejecutar la IA: $error')),
      );
    }
  }

  String formatearFecha(dynamic valor) {
    if (valor is! Timestamp) {
      return 'Fecha no disponible';
    }

    final fecha = valor.toDate();

    String dos(int numero) => numero.toString().padLeft(2, '0');

    return '${dos(fecha.day)}/${dos(fecha.month)}/'
        '${fecha.year} ${dos(fecha.hour)}:'
        '${dos(fecha.minute)}';
  }

  Future<void> iniciarRevision(
    BuildContext context,

    String profesionalId,

    String estado,
  ) async {
    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null ||
        usuario.uid != profesionalId ||
        estado != 'pendiente') {
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('casos').doc(casoId).update({
        'estado': 'en_revision',
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caso marcado como en revisión.')),
      );
    } on FirebaseException catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo iniciar la revisión: ${error.message}'),
        ),
      );
    }
  }

  Widget dato(String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            titulo,

            style: const TextStyle(fontWeight: FontWeight.bold, color: verde),
          ),

          const SizedBox(height: 5),

          SelectableText(valor),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),

      appBar: AppBar(
        title: const Text('Detalle del caso'),

        backgroundColor: verde,

        foregroundColor: Colors.white,
      ),

      body: usuario == null
          ? const Center(child: Text('Debes iniciar sesión.'))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('casos')
                  .doc(casoId)
                  .snapshots(),

              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'No se pudo cargar el caso:\n${snapshot.error}',

                      textAlign: TextAlign.center,
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.data!.exists) {
                  return const Center(child: Text('El caso no existe.'));
                }

                final datos = snapshot.data!.data()!;

                final profesionalId = datos['profesionalId']?.toString() ?? '';

                final pacienteId = datos['pacienteId']?.toString() ?? '';

                final estado = datos['estado']?.toString() ?? 'pendiente';

                if (profesionalId != usuario.uid) {
                  return const Center(
                    child: Text('Este caso no está asignado a tu cuenta.'),
                  );
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,

                    children: [
                      const Icon(
                        Icons.assignment_outlined,

                        color: verde,

                        size: 70,
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'Solicitud del paciente',

                        textAlign: TextAlign.center,

                        style: TextStyle(
                          fontSize: 23,

                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 25),

                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),

                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,

                            children: [
                              dato('Código del caso', casoId),

                              dato(
                                'Estado',

                                estado == 'en_revision'
                                    ? 'En revisión'
                                    : estado == 'pendiente'
                                    ? 'Pendiente'
                                    : estado,
                              ),

                              dato(
                                'Fecha de solicitud',

                                formatearFecha(datos['fechaCreacion']),
                              ),

                              dato('Identificador del paciente', pacienteId),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      Card(
                        color: const Color(0xFFEAF6F4),

                        child: Padding(
                          padding: const EdgeInsets.all(18),

                          child: Column(
                            children: [
                              const Icon(
                                Icons.image_not_supported_outlined,

                                color: verde,

                                size: 40,
                              ),

                              const SizedBox(height: 10),

                              const Text(
                                'Fotografía clínica',

                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),

                              const SizedBox(height: 8),

                              FutureBuilder<Uint8List>(
                                future: obtenerFotografia(),

                                builder: (context, snapshotFoto) {
                                  if (snapshotFoto.connectionState ==
                                      ConnectionState.waiting) {
                                    return const CircularProgressIndicator();
                                  }

                                  if (snapshotFoto.hasError) {
                                    return Text(
                                      'No se pudo cargar la fotografía:\n${snapshotFoto.error}',

                                      textAlign: TextAlign.center,
                                    );
                                  }

                                  if (!snapshotFoto.hasData) {
                                    return const Text(
                                      'No se recibió ninguna fotografía.',
                                    );
                                  }

                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(12),

                                    child: Image.memory(
                                      snapshotFoto.data!,

                                      fit: BoxFit.contain,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      if (estado == 'pendiente')
                        ElevatedButton.icon(
                          onPressed: () =>
                              iniciarRevision(context, profesionalId, estado),

                          icon: const Icon(Icons.play_arrow),

                          label: const Text('Iniciar revisión'),

                          style: ElevatedButton.styleFrom(
                            backgroundColor: verde,

                            foregroundColor: Colors.white,

                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),

                      if (estado == 'en_revision') ...[
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(18),

                            child: Text(
                              'El caso está en revisión. '
                              'Puedes continuar con el análisis '
                              'de la fotografía mediante inteligencia artificial.',

                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        ElevatedButton.icon(
                          onPressed: () => ejecutarAnalisisIA(context),

                          icon: const Icon(Icons.psychology_outlined),

                          label: const Text('Analizar con IA'),

                          style: ElevatedButton.styleFrom(
                            backgroundColor: verde,

                            foregroundColor: Colors.white,

                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}
