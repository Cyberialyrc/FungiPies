
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AsignarCasosScreen extends StatefulWidget {
  const AsignarCasosScreen({super.key});

  @override
  State<AsignarCasosScreen> createState() =>
      _AsignarCasosScreenState();
}

class _AsignarCasosScreenState extends State<AsignarCasosScreen> {
  static const Color verde = Color(0xFF168B83);

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? _casoProcesando;

  Future<void> _asignarCaso(
    String casoId,
    String profesionalId,
  ) async {
    setState(() {
      _casoProcesando = casoId;
    });

    try {
      final referencia = _db.collection('casos').doc(casoId);

      await _db.runTransaction((transaction) async {
        final documento = await transaction.get(referencia);

        if (!documento.exists) {
          throw Exception('El caso ya no existe.');
        }

        final datos = documento.data()!;

        if (datos['estado'] != 'pendiente' ||
            datos['profesionalId'] != null) {
          throw Exception(
            'Este caso ya fue asignado o cambió de estado.',
          );
        }

        transaction.update(referencia, {
          'profesionalId': profesionalId,
          'estado': 'en_revision',
        });
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Caso asignado correctamente.'),
          backgroundColor: verde,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo asignar el caso: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _casoProcesando = null;
        });
      }
    }
  }

  Future<void> _mostrarProfesionales(String casoId) async {
    try {
      // La lista de profesionales se obtiene mediante
      // una consulta limitada por rol y estado.
      final resultado = await _db
          .collection('usuarios')
          .where('rol', isEqualTo: 'profesional')
          .where('activo', isEqualTo: true)
          .get();

      if (!mounted) return;

      if (resultado.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No hay profesionales activos disponibles.',
            ),
          ),
        );
        return;
      }

      String? seleccionado;

      final profesionalId = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, actualizarDialogo) {
              return AlertDialog(
                title: const Text('Asignar profesional'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Selecciona quién revisará este caso.',
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Profesional',
                        border: OutlineInputBorder(),
                      ),
                      items: resultado.docs.map((doc) {
                        final datos = doc.data();

                        final nombre =
                            datos['nombre']?.toString() ??
                            'Profesional';

                        return DropdownMenuItem<String>(
                          value: doc.id,
                          child: Text(
                            nombre,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (valor) {
                        actualizarDialogo(() {
                          seleccionado = valor;
                        });
                      },
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('Cancelar'),
                  ),
                  ElevatedButton(
                    onPressed: seleccionado == null
                        ? null
                        : () {
                            Navigator.pop(
                              dialogContext,
                              seleccionado,
                            );
                          },
                    child: const Text('Asignar'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (profesionalId == null || !mounted) return;

      await _asignarCaso(casoId, profesionalId);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al cargar profesionales: $error'),
        ),
      );
    }
  }

  String _fecha(dynamic valor) {
    if (valor is! Timestamp) {
      return 'Fecha no disponible';
    }

    final fecha = valor.toDate();

    String dos(int numero) =>
        numero.toString().padLeft(2, '0');

    return '${dos(fecha.day)}/${dos(fecha.month)}/'
        '${fecha.year} ${dos(fecha.hour)}:'
        '${dos(fecha.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      appBar: AppBar(
        title: const Text('Asignación de casos'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _db
            .collection('casos')
            .where('estado', isEqualTo: 'pendiente')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar los casos:\n'
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final casos = snapshot.data!.docs.toList();

          casos.sort((a, b) {
            final fechaA = a.data()['fechaCreacion'];
            final fechaB = b.data()['fechaCreacion'];

            final aMs = fechaA is Timestamp
                ? fechaA.millisecondsSinceEpoch
                : 0;

            final bMs = fechaB is Timestamp
                ? fechaB.millisecondsSinceEpoch
                : 0;

            return bMs.compareTo(aMs);
          });

          if (casos.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 75,
                      color: verde,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No hay casos pendientes',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: casos.length,
            itemBuilder: (context, index) {
              final documento = casos[index];
              final datos = documento.data();

              final procesando =
                  _casoProcesando == documento.id;

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            color: verde,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Solicitud pendiente',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Fecha: ${_fecha(datos['fechaCreacion'])}',
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        'Código: ${documento.id}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: procesando
                              ? null
                              : () => _mostrarProfesionales(
                                    documento.id,
                                  ),
                          icon: procesando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.person_add_alt_1,
                                ),
                          label: Text(
                            procesando
                                ? 'Asignando...'
                                : 'Asignar profesional',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
