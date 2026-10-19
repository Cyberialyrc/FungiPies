
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'mis_casos_screen.dart';
import 'crear_caso_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const Color verde = Color(0xFF168B83);

  Future<void> cerrarSesion() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = FirebaseAuth.instance.currentUser;

    final nombreUsuario = usuario?.displayName?.isNotEmpty == true
        ? usuario!.displayName!
        : 'paciente';

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),

      appBar: AppBar(
        title: const Text('FungiPies'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: cerrarSesion,
          ),
        ],
      ),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.health_and_safety,
                    size: 85,
                    color: verde,
                  ),

                  const SizedBox(height: 15),

                  Text(
                    '¡Bienvenido, $nombreUsuario!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    usuario?.email ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Panel del paciente',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: verde,
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Solicita una evaluación de salud '
                    'y consulta el seguimiento de tus casos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 30),

                  // NUEVA SOLICITUD
                  _tarjeta(
                    context,
                    icono: Icons.add_a_photo_outlined,
                    titulo: 'Nueva solicitud de evaluación',
                    descripcion:
                        'Selecciona un profesional y adjunta '
                        'una fotografía de la zona afectada.',
                    alPresionar: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const CrearCasoScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 15),

                  // MIS SOLICITUDES
                  _tarjeta(
                    context,
                    icono: Icons.folder_open_outlined,
                    titulo: 'Mis solicitudes',
                    descripcion:
                        'Consulta el estado de tus casos '
                        'y su seguimiento profesional.',
                    alPresionar: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const MisCasosScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 15),

                  // PERFIL DEL PACIENTE
                  _tarjeta(
                    context,
                    icono: Icons.person_outline,
                    titulo: 'Mi perfil',
                    descripcion:
                        'Consulta y actualiza tu '
                        'información personal.',
                    alPresionar: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const ProfileScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 30),

                  const Card(
                    color: Color(0xFFEAF6F4),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            color: verde,
                            size: 32,
                          ),

                          SizedBox(height: 10),

                          Text(
                            'Evaluación supervisada',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),

                          SizedBox(height: 8),

                          Text(
                            'Las fotografías serán evaluadas '
                            'por el profesional seleccionado. '
                            'Los resultados de inteligencia '
                            'artificial no se mostrarán '
                            'directamente al paciente.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'FungiPies es una herramienta de apoyo. '
                    'Sus resultados no sustituyen '
                    'una evaluación médica profesional.',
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
      ),
    );
  }

  // MÉTODO PARA CREAR LAS TARJETAS DEL MENÚ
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
