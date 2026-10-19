
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'register_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color verde = Color(0xFF168B83);

  final correoController = TextEditingController();
  final passwordController = TextEditingController();

  bool cargando = false;
  bool ocultarPassword = true;

  @override
  void dispose() {
    correoController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> iniciarSesion() async {
    if (cargando) return;

    final correo = correoController.text.trim();
    final password = passwordController.text;

    if (correo.isEmpty || password.isEmpty) {
      mostrarMensaje('Completa todos los campos');
      return;
    }

    setState(() {
      cargando = true;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: correo,
        password: password,
      );

      // AuthGate en main.dart detecta la sesión
      // y muestra automáticamente HomeScreen.

    } on FirebaseAuthException catch (e) {
      String mensaje;

      switch (e.code) {
        case 'invalid-email':
          mensaje = 'El correo electrónico no es válido';
          break;

        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          mensaje = 'Correo o contraseña incorrectos';
          break;

        case 'user-disabled':
          mensaje = 'Esta cuenta está deshabilitada';
          break;

        case 'too-many-requests':
          mensaje = 'Demasiados intentos. Intenta más tarde';
          break;

        case 'network-request-failed':
          mensaje = 'Comprueba tu conexión a Internet';
          break;

        default:
          mensaje = 'No se pudo iniciar sesión. Intenta nuevamente';
      }

      if (mounted) {
        mostrarMensaje(mensaje);
      }

    } catch (e) {
      if (mounted) {
        mostrarMensaje('Ocurrió un error inesperado');
      }

    } finally {
      if (mounted) {
        setState(() {
          cargando = false;
        });
      }
    }
  }

  void mostrarMensaje(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void abrirRegistro() {
    if (cargando) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RegisterScreen(),
      ),
    );
  }

  void recuperarContrasena() {
    if (cargando) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ForgotPasswordScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),

              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // LOGO
                    const Icon(
                      Icons.health_and_safety,
                      size: 90,
                      color: verde,
                    ),

                    const SizedBox(height: 15),

                    // NOMBRE DE LA APP
                    const Text(
                      'FungiPies',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: verde,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Reconocimiento y clasificación '
                      'de infecciones fúngicas en pies',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 40),

                    // CORREO ELECTRÓNICO
                    TextField(
                      controller: correoController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [
                        AutofillHints.email,
                      ],
                      enabled: !cargando,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                        hintText: 'ejemplo@gmail.com',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // CONTRASEÑA
                    TextField(
                      controller: passwordController,
                      obscureText: ocultarPassword,
                      enabled: !cargando,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [
                        AutofillHints.password,
                      ],
                      onSubmitted: (_) {
                        if (!cargando) {
                          iniciarSesion();
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(
                          Icons.lock_outline,
                        ),
                        border: const OutlineInputBorder(),

                        suffixIcon: IconButton(
                          tooltip: ocultarPassword
                              ? 'Mostrar contraseña'
                              : 'Ocultar contraseña',
                          onPressed: cargando
                              ? null
                              : () {
                                  setState(() {
                                    ocultarPassword =
                                        !ocultarPassword;
                                  });
                                },
                          icon: Icon(
                            ocultarPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                        ),
                      ),
                    ),

                    // RECUPERAR CONTRASEÑA
                    const SizedBox(height: 8),

                    Align(
                      alignment: Alignment.centerRight,

                      child: TextButton(
                        onPressed: cargando
                            ? null
                            : recuperarContrasena,

                        child: const Text(
                          '¿Olvidaste tu contraseña?',
                          style: TextStyle(
                            color: verde,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // BOTÓN INICIAR SESIÓN
                    SizedBox(
                      height: 52,

                      child: ElevatedButton(
                        onPressed: cargando
                            ? null
                            : iniciarSesion,

                        style: ElevatedButton.styleFrom(
                          backgroundColor: verde,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),

                        child: cargando
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Iniciar sesión',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // REGISTRARSE
                    TextButton(
                      onPressed: cargando
                          ? null
                          : abrirRegistro,

                      child: const Text(
                        '¿No tienes cuenta? Regístrate',
                        style: TextStyle(
                          color: verde,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    // AVISO MÉDICO
                    const Text(
                      'FungiPies es una herramienta experimental '
                      'de clasificación por inteligencia artificial. '
                      'No sustituye una evaluación médica profesional.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
