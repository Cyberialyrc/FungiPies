
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'detalle_caso_profesional_screen.dart';

// =====================================================
// PANTALLA PRINCIPAL DEL PROFESIONAL
// =====================================================

class ProfessionalHomeScreen extends StatelessWidget {
  const ProfessionalHomeScreen({super.key});

  static const Color verde = Color(0xFF168B83);

  Future<void> _cerrarSesion() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = FirebaseAuth.instance.currentUser;

    final nombre = usuario?.displayName?.isNotEmpty == true
        ? usuario!.displayName!
        : 'Profesional';

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      appBar: AppBar(
        title: const Text('FungiPies Profesional'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: _cerrarSesion,
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.medical_services_outlined,
                  size: 85,
                  color: verde,
                ),

                const SizedBox(height: 18),

                Text(
                  '¡Bienvenido, $nombre!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Panel del profesional de salud',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black54,
                  ),
                ),

                const SizedBox(height: 35),

                _tarjeta(
                  context,
                  icono: Icons.assignment_outlined,
                  titulo: 'Mis casos asignados',
                  descripcion:
                      'Consulta las solicitudes enviadas '
                      'por los pacientes a tu cuenta.',
                  alPresionar: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const CasosAsignadosScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 15),

                _tarjeta(
                  context,
                  icono: Icons.fact_check_outlined,
                  titulo: 'Evaluaciones realizadas',
                  descripcion:
                      'Consulta las revisiones profesionales '
                      'registradas.',
                  alPresionar: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Este módulo estará disponible '
                          'en una próxima etapa.',
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 30),

                const Text(
                  'La inteligencia artificial es una '
                  'herramienta de apoyo y no sustituye '
                  'el criterio clínico profesional.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tarjeta(
    BuildContext context, {
    required IconData icono,
    required String titulo,
    required String descripcion,
    required VoidCallback alPresionar,
  }) {
    return Card(
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(
          icono,
          size: 38,
          color: verde,
        ),
        title: Text(
          titulo,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(descripcion),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
        ),
        onTap: alPresionar,
      ),
    );
  }
}

// =====================================================
// PANTALLA DE CASOS ASIGNADOS
// =====================================================

class CasosAsignadosScreen extends StatelessWidget {
  const CasosAsignadosScreen({super.key});

  static const Color verde = Color(0xFF168B83);

  String formatearFecha(dynamic valor) {
    if (valor is! Timestamp) {
      return 'Fecha no disponible';
    }

    final fecha = valor.toDate();

    String dosDigitos(int numero) {
      return numero.toString().padLeft(2, '0');
    }

    return '${dosDigitos(fecha.day)}/'
        '${dosDigitos(fecha.month)}/'
        '${fecha.year} '
        '${dosDigitos(fecha.hour)}:'
        '${dosDigitos(fecha.minute)}';
  }

  String formatearEstado(String estado) {
    switch (estado) {
      case 'pendiente':
        return 'Pendiente';

      case 'en_revision':
        return 'En revisión';

      case 'evaluado':
        return 'Evaluado';

      case 'finalizado':
        return 'Finalizado';

      default:
        return estado;
    }
  }

  Color colorEstado(String estado) {
    switch (estado) {
      case 'pendiente':
        return Colors.orange;

      case 'en_revision':
        return Colors.blue;

      case 'evaluado':
      case 'finalizado':
        return Colors.green;

      default:
        return Colors.grey;
    }
  }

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
        title: const Text('Mis casos asignados'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('casos')
            .where(
              'profesionalId',
              isEqualTo: usuario.uid,
            )
            .snapshots(),
        builder: (context, snapshot) {
          // =====================================
          // ERROR DE FIRESTORE
          // =====================================

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudieron cargar los casos:\n'
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          // =====================================
          // CARGANDO
          // =====================================

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final casos = snapshot.data!.docs.toList();

          // Ordenar del más reciente al más antiguo.
          casos.sort((a, b) {
            final fechaA = a.data()['fechaCreacion'];
            final fechaB = b.data()['fechaCreacion'];

            final valorA = fechaA is Timestamp
                ? fechaA.millisecondsSinceEpoch
                : 0;

            final valorB = fechaB is Timestamp
                ? fechaB.millisecondsSinceEpoch
                : 0;

            return valorB.compareTo(valorA);
          });

          // =====================================
          // SIN CASOS
          // =====================================

          if (casos.isEmpty) {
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

                    SizedBox(height: 16),

                    Text(
                      'No tienes casos asignados',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    SizedBox(height: 8),

                    Text(
                      'Cuando un paciente seleccione '
                      'tu perfil y envíe una solicitud, '
                      'aparecerá aquí.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          // =====================================
          // LISTA DE CASOS
          // =====================================

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: casos.length,
            itemBuilder: (context, index) {
              final documento = casos[index];
              final datos = documento.data();

              final estado =
                  datos['estado']?.toString() ??
                      'Sin estado';

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                elevation: 2,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            DetalleCasoProfesionalScreen(
                          casoId: documento.id,
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.medical_services_outlined,
                              color: verde,
                            ),

                            const SizedBox(width: 10),

                            const Expanded(
                              child: Text(
                                'Caso asignado',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),

                            Icon(
                              Icons.circle,
                              size: 12,
                              color: colorEstado(estado),
                            ),

                            const SizedBox(width: 8),

                            const Icon(
                              Icons.chevron_right,
                              color: Colors.grey,
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        Row(
                          children: [
                            const Text(
                              'Estado: ',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(formatearEstado(estado)),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Fecha: '
                          '${formatearFecha(datos['fechaCreacion'])}',
                        ),

                        const SizedBox(height: 8),

                        SelectableText(
                          'Código: ${documento.id}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),

                        const SizedBox(height: 14),

                        const Divider(),

                        const SizedBox(height: 8),

                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Toca para revisar esta solicitud',
                                style: TextStyle(
                                  color: verde,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),

                            const Icon(
                              Icons.arrow_forward,
                              color: verde,
                            ),
                          ],
                        ),
                      ],
                    ),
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
