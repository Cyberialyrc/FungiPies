
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ValidarResultadoScreen extends StatefulWidget {
  final String casoId;
  final List<double> puntuaciones;

  const ValidarResultadoScreen({
    super.key,
    required this.casoId,
    required this.puntuaciones,
  });

  @override
  State<ValidarResultadoScreen> createState() =>
      _ValidarResultadoScreenState();
}

class _ValidarResultadoScreenState
    extends State<ValidarResultadoScreen> {
  static const Color verde = Color(0xFF168B83);

  static const List<String> categorias = [
    'Dermatofitos',
    'Levaduras',
    'Otros',
  ];

  final TextEditingController observacionesController =
      TextEditingController();

  final TextEditingController recomendacionesController =
      TextEditingController();

  String? categoriaSeleccionada;
  bool guardando = false;

  @override
  void initState() {
    super.initState();

    if (widget.puntuaciones.length == categorias.length &&
        widget.puntuaciones.every((valor) => valor.isFinite)) {
      int indiceMayor = 0;

      for (int i = 1; i < widget.puntuaciones.length; i++) {
        if (widget.puntuaciones[i] >
            widget.puntuaciones[indiceMayor]) {
          indiceMayor = i;
        }
      }

      categoriaSeleccionada = categorias[indiceMayor];
    }
  }

  @override
  void dispose() {
    observacionesController.dispose();
    recomendacionesController.dispose();
    super.dispose();
  }

  Future<void> guardarValidacion() async {
    if (guardando) return;

    final usuario = FirebaseAuth.instance.currentUser;
    final categoria = categoriaSeleccionada;
    final observaciones = observacionesController.text.trim();
    final recomendaciones = recomendacionesController.text.trim();

    if (usuario == null) {
      mostrarMensaje('Debes iniciar sesión nuevamente.');
      return;
    }

    if (categoria == null) {
      mostrarMensaje('Selecciona una categoría.');
      return;
    }

    if (observaciones.isEmpty) {
      mostrarMensaje('Escribe las observaciones profesionales.');
      return;
    }

    if (recomendaciones.isEmpty) {
      mostrarMensaje('Escribe las recomendaciones.');
      return;
    }

    setState(() {
      guardando = true;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final casoRef =
          firestore.collection('casos').doc(widget.casoId);

      final evaluacionRef =
          casoRef.collection('evaluaciones').doc('final');

      // Verificación previa para mostrar errores claros.
      // Las reglas de Firestore son la protección real.
      final casoSnapshot = await casoRef.get();

      if (!casoSnapshot.exists) {
        throw Exception('El caso no existe.');
      }

      final datosCaso = casoSnapshot.data()!;

      if (datosCaso['profesionalId'] != usuario.uid) {
        throw Exception(
          'No eres el profesional asignado a este caso.',
        );
      }

      if (datosCaso['estado'] != 'en_revision') {
        throw Exception(
          'El caso debe estar en revisión para validarlo.',
        );
      }

      // Ambas escrituras se confirman juntas.
      // Las reglas comprueban el estado final del batch.
      final batch = firestore.batch();

      batch.set(evaluacionRef, {
        'profesionalId': usuario.uid,
        'observaciones': observaciones,
        'conclusion': categoria,
        'recomendaciones': recomendaciones,
        'fecha': FieldValue.serverTimestamp(),
      });

      batch.update(casoRef, {
        'estado': 'revisado',
      });

      await batch.commit();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Evaluación profesional guardada correctamente.',
          ),
          backgroundColor: verde,
        ),
      );

      Navigator.pop(context);
    } on FirebaseException catch (e) {
      if (!mounted) return;

      if (e.code == 'permission-denied') {
        mostrarMensaje(
          'Permiso denegado. Revisa las reglas publicadas '
          'y el profesional asignado.',
        );
      } else {
        mostrarMensaje(
          'Error de Firebase: ${e.message ?? e.code}',
        );
      }
    } catch (e) {
      if (!mounted) return;
      mostrarMensaje('No se pudo guardar: $e');
    } finally {
      if (mounted) {
        setState(() {
          guardando = false;
        });
      }
    }
  }

  void mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final puntuacionesValidas =
        widget.puntuaciones.length == categorias.length &&
        widget.puntuaciones.every((valor) => valor.isFinite);

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      appBar: AppBar(
        title: const Text('Validación profesional'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.verified_user_outlined,
              size: 65,
              color: verde,
            ),
            const SizedBox(height: 12),
            const Text(
              'Revisión del resultado',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Revisa la sugerencia de la IA y registra '
              'tu evaluación profesional.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resultado preliminar de IA',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: verde,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (!puntuacionesValidas)
                      const Text(
                        'Las puntuaciones no tienen '
                        'el formato esperado.',
                      )
                    else
                      for (int i = 0;
                          i < categorias.length;
                          i++)
                        Padding(
                          padding:
                              const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(categorias[i]),
                                  Text(
                                    '${(widget.puntuaciones[i] * 100).toStringAsFixed(2)} %',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              LinearProgressIndicator(
                                value: widget.puntuaciones[i]
                                    .clamp(0.0, 1.0),
                                minHeight: 8,
                                color: verde,
                                backgroundColor:
                                    const Color(0xFFDCEBE8),
                              ),
                            ],
                          ),
                        ),

                    const Text(
                      'Las puntuaciones son experimentales '
                      'y no representan un diagnóstico clínico.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Evaluación del profesional',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: verde,
                      ),
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: categoriaSeleccionada,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Categoría',
                      ),
                      items: categorias.map((categoria) {
                        return DropdownMenuItem<String>(
                          value: categoria,
                          child: Text(categoria),
                        );
                      }).toList(),
                      onChanged: guardando
                          ? null
                          : (valor) {
                              setState(() {
                                categoriaSeleccionada = valor;
                              });
                            },
                    ),

                    const SizedBox(height: 20),

                    TextField(
                      controller: observacionesController,
                      enabled: !guardando,
                      maxLines: 5,
                      maxLength: 1000,
                      decoration: const InputDecoration(
                        labelText: 'Observaciones',
                        hintText:
                            'Describe los hallazgos de la evaluación...',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: recomendacionesController,
                      enabled: !guardando,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        labelText: 'Recomendaciones',
                        hintText:
                            'Escribe las recomendaciones profesionales...',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed:
                  guardando ? null : guardarValidacion,
              icon: guardando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                guardando
                    ? 'Guardando...'
                    : 'Guardar validación',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: verde,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Al guardar, el caso pasará a Revisado '
              'y la evaluación quedará disponible '
              'para el paciente. Esta acción no '
              'se puede editar desde la aplicación.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
