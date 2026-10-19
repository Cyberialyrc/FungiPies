import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'asignar_casos_screen.dart';
import 'admin_users_screen.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  static const Color verde = Color(0xFF168B83);

  @override
  Widget build(BuildContext context) {
    final usuario = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      appBar: AppBar(
        title: const Text('FungiPies Administrador'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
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
                  Icons.admin_panel_settings_outlined,
                  size: 85,
                  color: verde,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Panel de administración',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  usuario?.email ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 30),

                // GESTIÓN DE PROFESIONALES
                _tarjeta(
                  icono: Icons.people_outline,
                  titulo: 'Gestión de profesionales',
                  descripcion:
                      'Verificar y administrar las cuentas '
                      'de los profesionales de salud.',
                ),

                const SizedBox(height: 15),

                // ASIGNACIÓN DE CASOS (ACTIVADA)
                _tarjeta(
                  icono: Icons.assignment_ind_outlined,
                  titulo: 'Asignación de casos',
                  descripcion:
                      'Asignar solicitudes pendientes '
                      'a profesionales autorizados.',
                  alPresionar: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AsignarCasosScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 15),

                // GESTIÓN DE USUARIOS
                _tarjeta(
                  icono: Icons.manage_accounts_outlined,
                  titulo: 'Gestión de usuarios',
                  descripcion:
                      'Consultar los usuarios registrados '
                      'y administrar sus cuentas.',
                  alPresionar: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AdminUsersScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 30),

                const Text(
                  'Las operaciones administrativas '
                  'requieren autorización y deben '
                  'proteger la información de los pacientes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tarjeta({
    required IconData icono,
    required String titulo,
    required String descripcion,
    VoidCallback? alPresionar,
  }) {
    return Card(
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icono, size: 38, color: verde),
        title: Text(
          titulo,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(descripcion),
        ),
        trailing: Icon(
          alPresionar == null ? Icons.lock_outline : Icons.arrow_forward_ios,
          size: 20,
        ),
        onTap: alPresionar,
      ),
    );
  }
}
