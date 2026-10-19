import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import 'screens/admin_home_screen.dart';
import 'screens/professional_home_screen.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

// =====================================================
// CONFIGURACIÓN DE SUPABASE
// =====================================================

// Esta dirección corresponde a tu proyecto Supabase.
const String supabaseUrl = 'https://uvzkbwzswkayitaijgij.supabase.co/rest/v1/';

// Introduce aquí únicamente tu Publishable key.
// Nunca uses una clave sb_secret ni service_role.
const String supabasePublishableKey =
    'sb_publishable_38hQb6BHsh_YBPSXp8s-Vg_vaMtvKcA';

// =====================================================
// INICIO DE LA APLICACIÓN
// =====================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Primero inicializamos Firebase.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Después inicializamos Supabase.
  await Supabase.initialize(
    url: 'https://uvzkbwzswkayitaijgij.supabase.co',
    publishableKey: supabasePublishableKey,

    // Supabase utilizará el token de Firebase.
    accessToken: () async {
      final usuario = FirebaseAuth.instance.currentUser;

      if (usuario == null) {
        return null;
      }

      return await usuario.getIdToken();
    },
  );

  runApp(const FungiPiesApp());
}

// =====================================================
// APLICACIÓN PRINCIPAL
// =====================================================

class FungiPiesApp extends StatelessWidget {
  const FungiPiesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FungiPies',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF168B83)),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

// =====================================================
// CONTROL DE AUTENTICACIÓN Y ROLES
// =====================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const PantallaCarga();
        }

        if (authSnapshot.hasError) {
          return const PantallaEstado(
            titulo: 'Error de autenticación',
            mensaje: 'No se pudo comprobar la sesión.',
          );
        }

        final usuario = authSnapshot.data;

        if (usuario == null) {
          return const LoginScreen();
        }

        // Consultamos el perfil en Firestore.
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          key: ValueKey(usuario.uid),
          stream: FirebaseFirestore.instance
              .collection('usuarios')
              .doc(usuario.uid)
              .snapshots(),
          builder: (context, perfilSnapshot) {
            if (perfilSnapshot.connectionState == ConnectionState.waiting) {
              return const PantallaCarga();
            }

            if (perfilSnapshot.hasError) {
              return const PantallaEstado(
                titulo: 'No se pudo verificar tu perfil',
                mensaje:
                    'Comprueba tu conexión a Internet '
                    'e inténtalo nuevamente.',
              );
            }

            final documento = perfilSnapshot.data;

            if (documento == null || !documento.exists) {
              return const PantallaEstado(
                titulo: 'Perfil incompleto',
                mensaje:
                    'Tu cuenta existe, pero todavía no tiene '
                    'un perfil registrado en FungiPies. '
                    'Contacta al administrador para '
                    'completar tu registro.',
              );
            }

            final datos = documento.data();

            if (datos == null) {
              return const PantallaEstado(
                titulo: 'Perfil no disponible',
                mensaje:
                    'No se pudo leer la información '
                    'de tu perfil.',
              );
            }

            // La cuenta debe estar activa.
            if (datos['activo'] != true) {
              return const PantallaEstado(
                titulo: 'Cuenta no habilitada',
                mensaje:
                    'Tu cuenta no está activa. '
                    'Contacta al administrador.',
              );
            }

            final rol = datos['rol'];

            switch (rol) {
              case 'paciente':
                return const HomeScreen();

              case 'profesional':
                return const ProfessionalHomeScreen();

              case 'administrador':
                return const AdminHomeScreen();

              default:
                return const PantallaEstado(
                  titulo: 'Rol no válido',
                  mensaje:
                      'Tu cuenta no tiene un rol reconocido. '
                      'Contacta al administrador.',
                );
            }
          },
        );
      },
    );
  }
}

// =====================================================
// PANTALLA DE CARGA
// =====================================================

class PantallaCarga extends StatelessWidget {
  const PantallaCarga({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFF4FAF9),
      body: Center(child: CircularProgressIndicator(color: Color(0xFF168B83))),
    );
  }
}

// =====================================================
// PANTALLA DE ESTADO
// =====================================================

class PantallaEstado extends StatelessWidget {
  final String titulo;
  final String mensaje;

  const PantallaEstado({
    super.key,
    required this.titulo,
    required this.mensaje,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.health_and_safety,
                    size: 85,
                    color: Color(0xFF168B83),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    mensaje,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, color: Colors.black54),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Cerrar sesión'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF168B83),
                        foregroundColor: Colors.white,
                      ),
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
}
