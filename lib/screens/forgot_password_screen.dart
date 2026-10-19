
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  static const Color verde = Color(0xFF168B83);

  final _formKey = GlobalKey<FormState>();
  final _correoController = TextEditingController();

  bool _enviando = false;
  bool _enviado = false;

  Future<void> _recuperarContrasena() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _enviando = true;
    });

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _correoController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _enviado = true;
      });

    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String mensaje =
          'No se pudo procesar la solicitud. Inténtalo más tarde.';

      if (e.code == 'invalid-email') {
        mensaje = 'El correo electrónico no es válido.';
      } else if (e.code == 'too-many-requests') {
        mensaje =
            'Demasiados intentos. Espera unos minutos.';
      } else if (e.code == 'network-request-failed') {
        mensaje = 'Comprueba tu conexión a Internet.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );

    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ocurrió un error. Inténtalo nuevamente.',
          ),
        ),
      );

    } finally {
      if (mounted) {
        setState(() {
          _enviando = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _correoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),

      appBar: AppBar(
        title: const Text('Recuperar contraseña'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
      ),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),

            child: Form(
              key: _formKey,

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.lock_reset,
                    size: 95,
                    color: verde,
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    '¿Olvidaste tu contraseña?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Text(
                    'Ingresa el correo electrónico asociado '
                    'a tu cuenta de FungiPies para solicitar '
                    'un enlace de recuperación.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 30),

                  TextFormField(
                    controller: _correoController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [
                      AutofillHints.email,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                      hintText: 'ejemplo@gmail.com',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),

                    validator: (valor) {
                      final correo = valor?.trim() ?? '';

                      if (correo.isEmpty) {
                        return 'Ingresa tu correo electrónico';
                      }

                      if (!RegExp(
                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                      ).hasMatch(correo)) {
                        return 'Ingresa un correo válido';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 25),

                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _enviando
                          ? null
                          : _recuperarContrasena,

                      icon: _enviando
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.mark_email_read_outlined),

                      label: Text(
                        _enviando
                            ? 'Enviando...'
                            : 'Enviar enlace',
                      ),

                      style: ElevatedButton.styleFrom(
                        backgroundColor: verde,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),

                  if (_enviado) ...[
                    const SizedBox(height: 25),

                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2F3F0),
                        borderRadius: BorderRadius.circular(12),
                      ),

                      child: const Column(
                        children: [
                          Icon(
                            Icons.mark_email_read,
                            color: verde,
                            size: 40,
                          ),

                          SizedBox(height: 12),

                          Text(
                            'Solicitud procesada',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          SizedBox(height: 8),

                          Text(
                            'Si existe una cuenta asociada '
                            'a ese correo, recibirás un enlace '
                            'para restablecer tu contraseña. '
                            'Revisa también la carpeta de spam.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 25),

                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back),
                    label: const Text(
                      'Volver al inicio de sesión',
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
