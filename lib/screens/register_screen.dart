
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const Color verde = Color(0xFF168B83);

  final formKey = GlobalKey<FormState>();

  final nombreController = TextEditingController();
  final correoController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmarController = TextEditingController();

  bool ocultarPassword = true;
  bool aceptaTerminos = false;
  bool cargando = false;

  @override
  void dispose() {
    nombreController.dispose();
    correoController.dispose();
    passwordController.dispose();
    confirmarController.dispose();
    super.dispose();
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

  Future<void> registrar() async {
    if (cargando) return;
    if (!formKey.currentState!.validate()) return;

    if (!aceptaTerminos) {
      mostrarMensaje('Debes aceptar los términos de uso');
      return;
    }

    setState(() {
      cargando = true;
    });

    final nombre = nombreController.text.trim();
    final correo = correoController.text.trim();

    try {
      final credencial = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: correo,
        password: passwordController.text,
      );

      final usuario = credencial.user;

      if (usuario == null) {
        throw StateError('No se pudo obtener el usuario creado');
      }

      // Crear el perfil del nuevo paciente en Firestore.
      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(usuario.uid)
          .set({
        'nombre': nombre,
        'email': usuario.email,
        'telefono': '',
        'rol': 'paciente',
        'activo': true,
        'actualizadoEn': FieldValue.serverTimestamp(),
      });

      await usuario.updateDisplayName(nombre);

      if (!mounted) return;

      mostrarMensaje('¡Cuenta de paciente creada correctamente!');

      // AuthGate detectará la sesión iniciada.

    } on FirebaseAuthException catch (e) {
      String mensaje;

      switch (e.code) {
        case 'email-already-in-use':
          mensaje = 'Este correo ya está registrado';
          break;

        case 'invalid-email':
          mensaje = 'El correo electrónico no es válido';
          break;

        case 'weak-password':
          mensaje = 'La contraseña es demasiado débil';
          break;

        case 'operation-not-allowed':
          mensaje = 'El registro no está habilitado en Firebase';
          break;

        case 'network-request-failed':
          mensaje = 'Comprueba tu conexión a Internet';
          break;

        default:
          mensaje = 'No se pudo crear la cuenta: ${e.code}';
      }

      mostrarMensaje(mensaje);

    } on FirebaseException catch (e) {
      if (e.plugin == 'cloud_firestore') {
        mostrarMensaje(
          'La cuenta se creó, pero no se pudo guardar '
          'el perfil. Código: ${e.code}',
        );
      } else {
        mostrarMensaje('Ocurrió un error de Firebase');
      }

    } catch (e) {
      mostrarMensaje('Ocurrió un error inesperado');

    } finally {
      if (mounted) {
        setState(() {
          cargando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),

      appBar: AppBar(
        title: const Text('Registro de paciente'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
      ),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),

              child: Form(
                key: formKey,

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.person_add_alt_1,
                      size: 70,
                      color: verde,
                    ),

                    const SizedBox(height: 15),

                    const Text(
                      'Crear cuenta',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Regístrate como paciente para '
                      'utilizar FungiPies',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 30),

                    // NOMBRE
                    TextFormField(
                      controller: nombreController,
                      enabled: !cargando,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nombre completo',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final nombre = value?.trim() ?? '';

                        if (nombre.length < 2) {
                          return 'Ingresa un nombre válido';
                        }

                        if (nombre.length > 100) {
                          return 'Máximo 100 caracteres';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // CORREO
                    TextFormField(
                      controller: correoController,
                      enabled: !cargando,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final correo = value?.trim() ?? '';

                        if (!RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(correo)) {
                          return 'Ingresa un correo válido';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // CONTRASEÑA
                    TextFormField(
                      controller: passwordController,
                      enabled: !cargando,
                      obscureText: ocultarPassword,
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          onPressed: cargando
                              ? null
                              : () {
                                  setState(() {
                                    ocultarPassword = !ocultarPassword;
                                  });
                                },
                          icon: Icon(
                            ocultarPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.length < 8) {
                          return 'Mínimo 8 caracteres';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // CONFIRMAR CONTRASEÑA
                    TextFormField(
                      controller: confirmarController,
                      enabled: !cargando,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirmar contraseña',
                        prefixIcon: Icon(Icons.lock_reset),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value != passwordController.text) {
                          return 'Las contraseñas no coinciden';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    CheckboxListTile(
                      value: aceptaTerminos,
                      onChanged: cargando
                          ? null
                          : (value) {
                              setState(() {
                                aceptaTerminos = value ?? false;
                              });
                            },
                      title: const Text(
                        'Acepto los términos de uso y '
                        'la política de privacidad',
                        style: TextStyle(fontSize: 13),
                      ),
                      controlAffinity:
                          ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),

                    const SizedBox(height: 20),

                    // BOTÓN REGISTRO
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: cargando ? null : registrar,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: verde,
                          foregroundColor: Colors.white,
                        ),
                        child: cargando
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Crear cuenta',
                                style: TextStyle(fontSize: 16),
                              ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextButton(
                      onPressed: cargando
                          ? null
                          : () => Navigator.pop(context),
                      child: const Text(
                        '¿Ya tienes cuenta? Inicia sesión',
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
