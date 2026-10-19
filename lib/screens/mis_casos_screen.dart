
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MisCasosScreen extends StatelessWidget {
  const MisCasosScreen({super.key});

  static const Color verde = Color(0xFF168B83);

  @override
  Widget build(BuildContext context) {
    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null) {
      return const Scaffold(
        body: Center(
          child: Text('Debes iniciar sesión.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      appBar: AppBar(
        title: const Text('Mis solicitudes'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('casos')
            .where('pacienteId', isEqualTo: usuario.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudieron cargar las solicitudes.\n'
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: verde),
            );
          }

          final documentos = snapshot.data?.docs.toList() ?? [];

          documentos.sort((a, b) {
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

          if (documentos.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      size: 75,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 15),
                    Text(
                      'Todavía no tienes solicitudes',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Cuando registres una solicitud, '
                      'aparecerá aquí.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: documentos.length,
            itemBuilder: (context, index) {
              final documento = documentos[index];
              final datos = documento.data();

              final estado =
                  datos['estado']?.toString() ?? 'desconocido';

              final profesionalId = datos['profesionalId'];

              final fecha = datos['fechaCreacion'] is Timestamp
                  ? (datos['fechaCreacion'] as Timestamp).toDate()
                  : null;

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.assignment_outlined,
                            color: verde,
                            size: 30,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Solicitud de evaluación',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _colorEstado(estado)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _textoEstado(estado),
                          style: TextStyle(
                            color: _colorEstado(estado),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 17,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              fecha == null
                                  ? 'Fecha no disponible'
                                  : _formatearFecha(fecha),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Text(
                        profesionalId == null
                            ? 'Sin profesional asignado.'
                            : 'Profesional asignado.',
                        style: const TextStyle(
                          color: Colors.black54,
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Divider(),

                      SelectableText(
                        'Código: ${documento.id}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),

                      // El botón aparece únicamente
                      // cuando el caso está revisado.
                      if (estado == 'revisado') ...[
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      DetalleEvaluacionPacienteScreen(
                                    casoId: documento.id,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.description_outlined,
                            ),
                            label: const Text(
                              'Ver evaluación profesional',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: verde,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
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

  static Color _colorEstado(String estado) {
    switch (estado) {
      case 'pendiente':
        return Colors.orange.shade800;
      case 'en_revision':
        return Colors.blue.shade700;
      case 'revisado':
        return verde;
      default:
        return Colors.grey.shade700;
    }
  }

  static String _textoEstado(String estado) {
    switch (estado) {
      case 'preparando':
        return 'Preparando solicitud';
      case 'pendiente':
        return 'Pendiente';
      case 'en_revision':
        return 'En revisión';
      case 'revisado':
        return 'Revisado';
      default:
        return 'Estado no disponible';
    }
  }

  static String _formatearFecha(DateTime fecha) {
    String dosDigitos(int numero) {
      return numero.toString().padLeft(2, '0');
    }

    return '${dosDigitos(fecha.day)}/'
        '${dosDigitos(fecha.month)}/'
        '${fecha.year} - '
        '${dosDigitos(fecha.hour)}:'
        '${dosDigitos(fecha.minute)}';
  }
}

// ====================================================
// PANTALLA DE EVALUACIÓN PARA EL PACIENTE
// ====================================================

class DetalleEvaluacionPacienteScreen extends StatelessWidget {
  final String casoId;

  const DetalleEvaluacionPacienteScreen({
    super.key,
    required this.casoId,
  });

  static const Color verde = Color(0xFF168B83);

  @override
  Widget build(BuildContext context) {
    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null) {
      return const Scaffold(
        body: Center(
          child: Text('Debes iniciar sesión.'),
        ),
      );
    }

    final casoRef =
        FirebaseFirestore.instance.collection('casos').doc(casoId);

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      appBar: AppBar(
        title: const Text('Mi evaluación'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: casoRef.snapshots(),
        builder: (context, casoSnapshot) {
          if (casoSnapshot.hasError) {
            return const Center(
              child: Text('No se pudo consultar el caso.'),
            );
          }

          if (!casoSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: verde),
            );
          }

          final caso = casoSnapshot.data!.data();

          if (caso == null ||
              caso['pacienteId'] != usuario.uid ||
              caso['estado'] != 'revisado') {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'La evaluación todavía no está disponible.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return StreamBuilder<
              DocumentSnapshot<Map<String, dynamic>>>(
            stream: casoRef
                .collection('evaluaciones')
                .doc('final')
                .snapshots(),
            builder: (context, evaluacionSnapshot) {
              if (evaluacionSnapshot.hasError) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No se pudo cargar la evaluación.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              if (!evaluacionSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: verde),
                );
              }

              final evaluacion =
                  evaluacionSnapshot.data!.data();

              if (evaluacion == null) {
                return const Center(
                  child: Text(
                    'No se encontró la evaluación final.',
                  ),
                );
              }

              final conclusion =
                  evaluacion['conclusion']?.toString() ?? '';

              final observaciones =
                  evaluacion['observaciones']?.toString() ?? '';

              final recomendaciones =
                  evaluacion['recomendaciones']?.toString() ?? '';

              final fecha = evaluacion['fecha'] is Timestamp
                  ? (evaluacion['fecha'] as Timestamp).toDate()
                  : null;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 70,
                      color: verde,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Evaluación profesional',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tu solicitud ha sido revisada '
                      'por el profesional asignado.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),

                    _seccion(
                      titulo: 'Conclusión',
                      icono: Icons.fact_check_outlined,
                      contenido: conclusion,
                    ),

                    const SizedBox(height: 14),

                    _seccion(
                      titulo: 'Observaciones',
                      icono: Icons.notes_outlined,
                      contenido: observaciones,
                    ),

                    const SizedBox(height: 14),

                    _seccion(
                      titulo: 'Recomendaciones',
                      icono: Icons.medical_information_outlined,
                      contenido: recomendaciones,
                    ),

                    const SizedBox(height: 14),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              color: verde,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                fecha == null
                                    ? 'Fecha de revisión no disponible'
                                    : 'Fecha de revisión: '
                                        '${_formatearFecha(fecha)}',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Este resultado corresponde a una '
                      'evaluación del prototipo FungiPies. '
                      'No sustituye una consulta médica '
                      'ni debe utilizarse por sí solo '
                      'para tomar decisiones de tratamiento.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  static Widget _seccion({
    required String titulo,
    required IconData icono,
    required String contenido,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icono, color: verde),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              contenido.isEmpty
                  ? 'Información no disponible.'
                  : contenido,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatearFecha(DateTime fecha) {
    String dosDigitos(int numero) {
      return numero.toString().padLeft(2, '0');
    }

    return '${dosDigitos(fecha.day)}/'
        '${dosDigitos(fecha.month)}/'
        '${fecha.year} - '
        '${dosDigitos(fecha.hour)}:'
        '${dosDigitos(fecha.minute)}';
  }
}
