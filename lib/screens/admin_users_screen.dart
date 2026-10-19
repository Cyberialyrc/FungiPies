
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  static const Color verde = Color(0xFF168B83);

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? _usuarioProcesando;

  Future<void> _editarUsuario(
    QueryDocumentSnapshot<Map<String, dynamic>> documento,
  ) async {
    final datos = documento.data();
    final rolActual = datos['rol']?.toString();
    final activoActual = datos['activo'] == true;

    // No modificar cuentas administrativas ni la propia.
    if (documento.id == _auth.currentUser?.uid ||
        rolActual == 'administrador') {
      _mensaje('No puedes modificar esta cuenta.');
      return;
    }

    // Evitamos modificar documentos incompletos.
    const campos = [
      'nombre',
      'telefono',
      'email',
      'rol',
      'activo',
      'actualizadoEn',
    ];

    if (!campos.every(datos.containsKey) ||
        !['paciente', 'profesional'].contains(rolActual)) {
      _mensaje(
        'Este perfil está incompleto. '
        'Revísalo primero en Firebase Console.',
      );
      return;
    }

    String nuevoRol = rolActual!;
    bool nuevoActivo = activoActual;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, actualizar) {
            return AlertDialog(
              title: const Text('Administrar usuario'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      datos['nombre']?.toString() ?? 'Usuario',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(datos['email']?.toString() ?? ''),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<String>(
                      initialValue: nuevoRol,
                      decoration: const InputDecoration(
                        labelText: 'Rol',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'paciente',
                          child: Text('Paciente'),
                        ),
                        DropdownMenuItem(
                          value: 'profesional',
                          child: Text('Profesional'),
                        ),
                      ],
                      onChanged: (valor) {
                        if (valor != null) {
                          actualizar(() => nuevoRol = valor);
                        }
                      },
                    ),
                    const SizedBox(height: 15),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Cuenta activa'),
                      value: nuevoActivo,
                      activeColor: verde,
                      onChanged: (valor) {
                        actualizar(() => nuevoActivo = valor);
                      },
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Asigna el rol profesional únicamente '
                      'a cuentas cuya identidad y credenciales '
                      'hayas verificado.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, false),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, true),
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmar != true || !mounted) return;

    if (nuevoRol == rolActual &&
        nuevoActivo == activoActual) {
      _mensaje('No se realizaron cambios.');
      return;
    }

    setState(() => _usuarioProcesando = documento.id);

    try {
      final referencia =
          _db.collection('usuarios').doc(documento.id);

      await _db.runTransaction((transaccion) async {
        final actual = await transaccion.get(referencia);

        if (!actual.exists) {
          throw Exception('El usuario ya no existe.');
        }

        final perfil = actual.data()!;

        if (perfil['rol'] != rolActual ||
            perfil['activo'] != activoActual) {
          throw Exception(
            'La cuenta cambió mientras la editabas. '
            'Vuelve a intentarlo.',
          );
        }

        transaccion.update(referencia, {
          'rol': nuevoRol,
          'activo': nuevoActivo,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });
      });

      _mensaje('Usuario actualizado correctamente.');
    } catch (error) {
      _mensaje('No se pudo actualizar: $error');
    } finally {
      if (mounted) {
        setState(() => _usuarioProcesando = null);
      }
    }
  }

  void _mensaje(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      appBar: AppBar(
        title: const Text('Gestión de usuarios'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _db.collection('usuarios').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar usuarios:\n${snapshot.error}',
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

          final usuarios = snapshot.data!.docs.toList();

          usuarios.sort((a, b) {
            final aNombre =
                (a.data()['nombre'] ?? '').toString();
            final bNombre =
                (b.data()['nombre'] ?? '').toString();

            return aNombre
                .toLowerCase()
                .compareTo(bNombre.toLowerCase());
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: usuarios.length,
            itemBuilder: (context, index) {
              final documento = usuarios[index];
              final datos = documento.data();

              final nombre =
                  (datos['nombre'] ?? 'Sin nombre').toString();
              final email =
                  (datos['email'] ?? '').toString();
              final telefono =
                  (datos['telefono'] ?? '').toString();
              final rol =
                  (datos['rol'] ?? 'Sin rol').toString();
              final activo = datos['activo'] == true;

              final esAdmin = rol == 'administrador';
              final esPropio =
                  documento.id == _auth.currentUser?.uid;
              final procesando =
                  _usuarioProcesando == documento.id;

              final perfilCompleto = [
                'nombre',
                'telefono',
                'email',
                'rol',
                'activo',
                'actualizadoEn',
              ].every(datos.containsKey);

              final editable = !esAdmin &&
                  !esPropio &&
                  perfilCompleto &&
                  ['paciente', 'profesional'].contains(rol);

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor:
                                Color(0xFFE0F2F1),
                            child: Icon(
                              Icons.person_outline,
                              color: verde,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nombre,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  email,
                                  style: const TextStyle(
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text('Teléfono: $telefono'),
                      const SizedBox(height: 8),
                      Text('Rol: $rol'),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            activo
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: activo
                                ? Colors.green
                                : Colors.red,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            activo
                                ? 'Cuenta activa'
                                : 'Cuenta desactivada',
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: editable &&
                                  _usuarioProcesando == null
                              ? () => _editarUsuario(documento)
                              : null,
                          icon: procesando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.edit_outlined),
                          label: Text(
                            procesando
                                ? 'Guardando...'
                                : editable
                                    ? 'Administrar cuenta'
                                    : 'Edición no disponible',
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
