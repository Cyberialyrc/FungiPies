import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';

import 'package:supabase_flutter/supabase_flutter.dart' hide User;

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color verde = Color(0xFF168B83);

  final _formKey = GlobalKey<FormState>();

  final _nombreController = TextEditingController();

  final _telefonoController = TextEditingController();

  bool _cargando = true;

  bool _guardando = false;

  bool _probandoConexion = false;

  bool _perfilExiste = false;

  String? _errorCarga;

  User? get _usuario => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();

    _cargarPerfil();
  }

  Future<void> _cargarPerfil() async {
    if (mounted) {
      setState(() {
        _cargando = true;

        _errorCarga = null;
      });
    }

    try {
      final usuario = _usuario;

      if (usuario == null) {
        throw StateError('Debes iniciar sesión.');
      }

      final documento = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(usuario.uid)
          .get();

      if (!mounted) return;

      _perfilExiste = documento.exists;

      final datos = documento.data() ?? {};

      _nombreController.text =
          datos['nombre']?.toString() ?? usuario.displayName ?? '';

      _telefonoController.text = datos['telefono']?.toString() ?? '';
    } on FirebaseException catch (e) {
      if (!mounted) return;

      _errorCarga = e.code == 'permission-denied'
          ? 'No tienes permiso para consultar este perfil.'
          : 'No se pudo cargar el perfil: ${e.code}';
    } catch (e) {
      if (!mounted) return;

      _errorCarga = 'No se pudo cargar el perfil.';
    } finally {
      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
    }
  }

  Future<void> _guardarPerfil() async {
    if (_guardando || !_perfilExiste) return;

    if (!_formKey.currentState!.validate()) return;

    final usuario = _usuario;

    if (usuario == null) {
      _mostrarMensaje('Debes iniciar sesión.');

      return;
    }

    setState(() {
      _guardando = true;
    });

    final nombre = _nombreController.text.trim();

    final telefono = _telefonoController.text.trim();

    try {
      // Actualizar únicamente los campos editables.

      // NO modificar rol ni activo.

      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(usuario.uid)
          .update({
            'nombre': nombre,

            'telefono': telefono,

            'actualizadoEn': FieldValue.serverTimestamp(),
          });

      await usuario.updateDisplayName(nombre);

      if (!mounted) return;

      _mostrarMensaje('Perfil actualizado correctamente.');
    } on FirebaseException catch (e) {
      if (!mounted) return;

      if (e.code == 'permission-denied') {
        _mostrarMensaje(
          'Firebase rechazó la actualización. '
          'Revisaremos los permisos del perfil.',
        );
      } else {
        _mostrarMensaje('No se pudo guardar: ${e.code}');
      }
    } catch (e) {
      if (!mounted) return;

      _mostrarMensaje('No se pudo actualizar el perfil.');
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  Future<void> _probarConexionSegura() async {
    if (_probandoConexion) return;

    final usuario = _usuario;
    if (usuario == null) {
      _mostrarMensaje('Debes iniciar sesión.');
      return;
    }

    setState(() => _probandoConexion = true);

    try {
      final token = await usuario.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw StateError('No se pudo obtener el token de Firebase.');
      }

      final respuesta = await Supabase.instance.client.functions.invoke(
        'sincronizar-permisos-caso',
        body: <String, dynamic>{'casoId': 'OAB3Cdcc9k9YfWuAytSX'},
        headers: {'Authorization': 'Bearer $token'},
      );

      if (!mounted) return;

      final datos = respuesta.data;
      if (respuesta.status == 200 &&
          datos is Map &&
          datos['estado'] == 'autenticado') {
        _mostrarMensaje('¡Conexión segura verificada con Firebase!');
      } else {
        _mostrarErrorConexion(
          'HTTP ${respuesta.status}',
          'Respuesta: ${_resumirError(datos)}',
        );
      }
    } on FunctionException catch (e) {
      if (!mounted) return;
      _mostrarErrorConexion(
        'Error HTTP ${e.status}',
        'Motivo: ${_resumirError(e.toString())}\n'
            'Detalle: ${_resumirError(e.details)}',
      );
    } catch (e) {
      if (!mounted) return;
      _mostrarErrorConexion(
        'Error de conexión',
        'Tipo: ${e.runtimeType}. Revisa la conexión y la configuración.',
      );
    } finally {
      if (mounted) setState(() => _probandoConexion = false);
    }
  }

  String _resumirError(Object? valor) {
    // No incluir credenciales, JWT ni respuestas completas en la pantalla.
    final texto = (valor ?? 'Sin detalles').toString();
    final sinJwt = texto.replaceAll(
      RegExp(r'eyJ[A-Za-z0-9_-]+\.eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'),
      '[TOKEN OCULTO]',
    );
    return sinJwt.length > 500 ? '${sinJwt.substring(0, 500)}...' : sinJwt;
  }

  void _mostrarErrorConexion(String titulo, String detalle) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: SingleChildScrollView(child: SelectableText(detalle)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _mostrarMensaje(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  void dispose() {
    _nombreController.dispose();

    _telefonoController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = _usuario;

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),

      appBar: AppBar(
        title: const Text('Mi perfil'),

        backgroundColor: verde,

        foregroundColor: Colors.white,
      ),

      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: verde))
          : _errorCarga != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    const Icon(
                      Icons.error_outline,

                      color: Colors.red,

                      size: 55,
                    ),

                    const SizedBox(height: 15),

                    Text(_errorCarga!, textAlign: TextAlign.center),

                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: _cargarPerfil,

                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            )
          : usuario == null
          ? const Center(child: Text('Debes iniciar sesión.'))
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),

                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,

                    children: [
                      const CircleAvatar(
                        radius: 52,

                        backgroundColor: Color(0xFFE2F3F0),

                        child: Icon(Icons.person, size: 65, color: verde),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        'Mi información personal',

                        textAlign: TextAlign.center,

                        style: TextStyle(
                          fontSize: 25,

                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Consulta y actualiza tus datos.',

                        textAlign: TextAlign.center,

                        style: TextStyle(color: Colors.black54),
                      ),

                      if (!_perfilExiste) ...[
                        const SizedBox(height: 24),

                        Container(
                          padding: const EdgeInsets.all(16),

                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3CD),

                            borderRadius: BorderRadius.circular(12),
                          ),

                          child: const Column(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,

                                color: Colors.orange,

                                size: 38,
                              ),

                              SizedBox(height: 10),

                              Text(
                                'Perfil incompleto',

                                style: TextStyle(
                                  fontWeight: FontWeight.bold,

                                  fontSize: 17,
                                ),
                              ),

                              SizedBox(height: 8),

                              Text(
                                'Tu cuenta existe en Firebase '
                                'Authentication, pero todavía '
                                'no tiene un perfil registrado '
                                'en Firestore. Contacta al '
                                'administrador para repararlo.',

                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 30),

                      Form(
                        key: _formKey,

                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,

                          children: [
                            TextFormField(
                              controller: _nombreController,

                              enabled: _perfilExiste && !_guardando,

                              textCapitalization: TextCapitalization.words,

                              decoration: const InputDecoration(
                                labelText: 'Nombre completo',

                                prefixIcon: Icon(Icons.person_outline),

                                border: OutlineInputBorder(),
                              ),

                              validator: (valor) {
                                final nombre = valor?.trim() ?? '';

                                if (nombre.length < 2) {
                                  return 'El nombre es muy corto';
                                }

                                if (nombre.length > 100) {
                                  return 'Máximo 100 caracteres';
                                }

                                return null;
                              },
                            ),

                            const SizedBox(height: 18),

                            TextFormField(
                              initialValue: usuario.email ?? '',

                              readOnly: true,

                              decoration: const InputDecoration(
                                labelText: 'Correo electrónico',

                                prefixIcon: Icon(Icons.email_outlined),

                                border: OutlineInputBorder(),

                                helperText: 'El correo no se modifica aquí.',
                              ),
                            ),

                            const SizedBox(height: 18),

                            TextFormField(
                              controller: _telefonoController,

                              enabled: _perfilExiste && !_guardando,

                              keyboardType: TextInputType.phone,

                              maxLength: 15,

                              decoration: const InputDecoration(
                                labelText: 'Teléfono (opcional)',

                                prefixIcon: Icon(Icons.phone_outlined),

                                border: OutlineInputBorder(),
                              ),

                              validator: (valor) {
                                final telefono = valor?.trim() ?? '';

                                if (telefono.isNotEmpty &&
                                    !RegExp(r'^\+?[0-9]{7,15}$')
                                        .hasMatch(telefono)) {
                                  return 'Ingresa un teléfono válido';
                                }

                                return null;
                              },
                            ),

                            const SizedBox(height: 24),

                            SizedBox(
                              height: 52,

                              child: ElevatedButton.icon(
                                onPressed: _guardando || !_perfilExiste
                                    ? null
                                    : _guardarPerfil,

                                icon: _guardando
                                    ? const SizedBox(
                                        height: 20,

                                        width: 20,

                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,

                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.save_outlined),

                                label: Text(
                                  _guardando
                                      ? 'Guardando...'
                                      : 'Guardar cambios',
                                ),

                                style: ElevatedButton.styleFrom(
                                  backgroundColor: verde,

                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      OutlinedButton.icon(
                        onPressed: _probandoConexion
                            ? null
                            : _probarConexionSegura,

                        icon: _probandoConexion
                            ? const SizedBox(
                                width: 18,

                                height: 18,

                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.verified_user_outlined),

                        label: Text(
                          _probandoConexion
                              ? 'Comprobando conexión...'
                              : 'Probar conexión segura',
                        ),
                      ),

                      const SizedBox(height: 25),

                      const Text(
                        'Tus datos se guardan en tu cuenta '
                        'de FungiPies. No incluyas '
                        'información médica en estos campos.',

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
}
