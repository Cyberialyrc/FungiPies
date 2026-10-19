import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';

import 'package:image_picker/image_picker.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

class CrearCasoScreen extends StatefulWidget {

  const CrearCasoScreen({super.key});

  @override

  State<CrearCasoScreen> createState() => _CrearCasoScreenState();

}

class _CrearCasoScreenState extends State<CrearCasoScreen> {

  static const Color verde = Color(0xFF168B83);

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final ImagePicker _picker = ImagePicker();

  String? _profesionalSeleccionado;

  XFile? _imagen;

  Uint8List? _bytesImagen;

  bool _guardando = false;

  bool _seleccionandoImagen = false;

  // Se conserva durante los reintentos en esta pantalla.
  String? _casoPendienteId;

  Future<void> _seleccionarImagen(ImageSource origen) async {

    if (_guardando || _seleccionandoImagen) return;

    setState(() => _seleccionandoImagen = true);

    try {

      final imagen = await _picker.pickImage(

        source: origen,

        imageQuality: 85,

        maxWidth: 1600,

      );

      if (imagen == null) return;

      final bytes = await imagen.readAsBytes();

      // Límite preventivo de 5 MB.

      if (bytes.length > 5 * 1024 * 1024) {

        _mensaje('La fotografía debe pesar menos de 5 MB.');

        return;

      }

      if (!mounted) return;

      setState(() {

        _imagen = imagen;

        _bytesImagen = bytes;

      });

    } catch (error) {

      _mensaje('No se pudo seleccionar la fotografía: $error');

    } finally {

      if (mounted) {

        setState(() => _seleccionandoImagen = false);

      }

    }

  }

  Future<void> _mostrarOpcionesImagen() async {

    await showModalBottomSheet<void>(

      context: context,

      builder: (contexto) {

        return SafeArea(

          child: Wrap(

            children: [

              ListTile(

                leading: const Icon(Icons.camera_alt_outlined),

                title: const Text('Tomar fotografía'),

                onTap: () {

                  Navigator.pop(contexto);

                  _seleccionarImagen(ImageSource.camera);

                },

              ),

              ListTile(

                leading: const Icon(Icons.photo_library_outlined),

                title: const Text('Elegir de galería'),

                onTap: () {

                  Navigator.pop(contexto);

                  _seleccionarImagen(ImageSource.gallery);

                },

              ),

            ],

          ),

        );

      },

    );

  }

  void _quitarImagen() {

    if (_guardando || _seleccionandoImagen) return;

    setState(() {

      _imagen = null;

      _bytesImagen = null;

    });

  }

  String? _tipoImagen(Uint8List bytes) {

    if (bytes.length >= 3 &&

        bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {

      return 'image/jpeg';

    }

    if (bytes.length >= 8 &&

        bytes[0] == 137 && bytes[1] == 80 && bytes[2] == 78 &&

        bytes[3] == 71 && bytes[4] == 13 && bytes[5] == 10 &&

        bytes[6] == 26 && bytes[7] == 10) {

      return 'image/png';

    }

    if (bytes.length >= 12 &&

        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&

        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {

      return 'image/webp';

    }

    return null;

  }

  Future<void> _crearSolicitud() async {

    if (_guardando) return;

    final usuario = _auth.currentUser;

    if (usuario == null) {

      _mensaje('Debes iniciar sesión.');

      return;

    }

    final profesionalId = _profesionalSeleccionado;

    if (profesionalId == null) {

      _mensaje('Selecciona un profesional.');

      return;

    }

    // Por ahora la fotografía es obligatoria: solo la función de subida

    // puede finalizar el caso de forma segura desde el servidor.

    final bytes = _bytesImagen;

    if (bytes == null || bytes.isEmpty) {

      _mensaje('Selecciona una fotografía de prueba.');

      return;

    }

    if (bytes.length > 5 * 1024 * 1024) {

      _mensaje('La fotografía no debe superar los 5 MB.');

      return;

    }

    final tipo = _tipoImagen(bytes);

    if (tipo == null) {

      _mensaje('Selecciona una imagen JPEG, PNG o WebP válida.');

      return;

    }

    setState(() => _guardando = true);

    DocumentReference<Map<String, dynamic>>? referencia;

    var etapa = 'crear la solicitud';

    try {

      if (_casoPendienteId == null) {
        // Cada solicitud recibe un identificador nuevo.
        referencia = _db.collection('casos').doc();
        _casoPendienteId = referencia.id;
        await referencia.set({
          'pacienteId': usuario.uid,
          'profesionalId': profesionalId,
          'estado': 'preparando',
          'fechaCreacion': FieldValue.serverTimestamp(),
        });
      } else {
        // Si hubo un fallo anterior, recuperar el mismo caso.
        referencia = _db.collection('casos').doc(_casoPendienteId);
        final casoExistente = await referencia.get();
        if (!casoExistente.exists) {
          throw StateError('No se encontró el caso pendiente.');
        }
        final datos = casoExistente.data()!;
        if (datos['pacienteId'] != usuario.uid ||
            datos['profesionalId'] != profesionalId) {
          throw StateError(
            'El caso pendiente corresponde a otro paciente o profesional. '
            'Vuelve a seleccionar el profesional original.',
          );
        }
        if (datos['estado'] == 'pendiente' &&
            datos['fotoRuta'] is String) {
          // Una respuesta pudo perderse después de completar la subida.
          if (!mounted) return;
          _mensaje('La solicitud ya se había enviado correctamente.');
          Navigator.pop(context);
          return;
        }
        if (datos['estado'] != 'preparando' ||
            datos['fotoRuta'] != null) {
          throw StateError('El caso ya no permite subir una fotografía.');
        }
      }

      final token = await usuario.getIdToken(true);

      if (token == null || token.isEmpty) {

        throw StateError('No se pudo obtener el token de Firebase');

      }

      final funciones = Supabase.instance.client.functions;

      etapa = 'sincronizar los permisos';

      final permisos = await funciones.invoke(

        'sincronizar-permisos-caso',

        body: <String, dynamic>{'casoId': referencia.id},

        headers: {'Authorization': 'Bearer $token'},

      );

      final datosPermisos = permisos.data;

      if (permisos.status != 200 ||

          datosPermisos is! Map ||

          datosPermisos['estado'] != 'permisos_sincronizados') {

        throw StateError('La sincronización no fue confirmada: $datosPermisos');

      }

      etapa = 'subir y vincular la fotografía';

      final subida = await funciones.invoke(

        'subir-foto-caso',

        body: bytes,

        headers: {

          'Authorization': 'Bearer $token',

          'x-caso-id': referencia.id,

          'Content-Type': tipo,

        },

      );

      final datosSubida = subida.data;

      if (subida.status != 200 ||

          datosSubida is! Map ||

          datosSubida['estado'] != 'foto_subida' ||

          datosSubida['casoId'] != referencia.id ||

          datosSubida['ruta'] is! String) {

        throw StateError('La subida no fue confirmada: $datosSubida');

      }

      // La Edge Function registra fotoRuta, fotoBucket y estado en Firestore.

      // El cliente no tiene permiso para modificar esos campos.

      if (!mounted) return;

      _mensaje('Solicitud y fotografía enviadas correctamente.');

      Navigator.pop(context);

    } catch (error) {

      // No intentamos cambiar el estado desde Flutter: las reglas lo prohíben.

      // Si hubo un fallo, el caso puede permanecer en estado "preparando".

      final id = referencia?.id;

      _mensaje('No se pudo completar $etapa: $error'

          '${id == null ? '' : ' (Caso: $id)'}');

    } finally {

      if (mounted) setState(() => _guardando = false);

    }

  }

  void _mensaje(String mensaje) {

    if (!mounted) return;

    ScaffoldMessenger.of(context)

        .showSnackBar(SnackBar(content: Text(mensaje)));

  }

  @override

  Widget build(BuildContext context) {

    final ocupada = _guardando || _seleccionandoImagen;

    return Scaffold(

      backgroundColor: const Color(0xFFF4FAF9),

      appBar: AppBar(

        title: const Text('Nueva solicitud'),

        backgroundColor: verde,

        foregroundColor: Colors.white,

      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(

        stream: _db

            .collection('profesionales_publicos')

            .where('activo', isEqualTo: true)

            .snapshots(),

        builder: (context, snapshot) {

          if (snapshot.hasError) {

            return Center(

              child: Padding(

                padding: const EdgeInsets.all(24),

                child: Text(

                  'Error al cargar profesionales:\n'

                  '${snapshot.error}',

                  textAlign: TextAlign.center,

                ),

              ),

            );

          }

          if (!snapshot.hasData) {

            return const Center(child: CircularProgressIndicator());

          }

          final profesionales = snapshot.data!.docs;

          final seleccionValida =

              _profesionalSeleccionado != null &&

              profesionales.any((doc) => doc.id == _profesionalSeleccionado);

          return SingleChildScrollView(

            padding: const EdgeInsets.all(24),

            child: Center(

              child: ConstrainedBox(

                constraints: const BoxConstraints(maxWidth: 520),

                child: Column(

                  crossAxisAlignment: CrossAxisAlignment.stretch,

                  children: [

                    const Icon(

                      Icons.medical_services_outlined,

                      size: 75,

                      color: verde,

                    ),

                    const SizedBox(height: 20),

                    const Text(

                      'Solicitar evaluación',

                      textAlign: TextAlign.center,

                      style: TextStyle(

                        fontSize: 24,

                        fontWeight: FontWeight.bold,

                      ),

                    ),

                    const SizedBox(height: 10),

                    const Text(

                      'Selecciona al profesional que '

                      'revisará tu solicitud y prepara '

                      'una fotografía de la zona afectada.',

                      textAlign: TextAlign.center,

                      style: TextStyle(color: Colors.black54),

                    ),

                    const SizedBox(height: 30),

                    DropdownButtonFormField<String>(

                      isExpanded: true,

                      initialValue: seleccionValida

                          ? _profesionalSeleccionado

                          : null,

                      decoration: const InputDecoration(

                        labelText: 'Profesional de salud',

                        border: OutlineInputBorder(),

                        prefixIcon: Icon(Icons.person_search),

                      ),

                      hint: const Text('Selecciona un profesional'),

                      items: profesionales.map((doc) {

                        final datos = doc.data();

                        final nombre =

                            datos['nombre']?.toString() ?? 'Profesional';

                        final especialidad =

                            datos['especialidad']?.toString() ??

                            'Sin especialidad';

                        return DropdownMenuItem<String>(

                          value: doc.id,

                          child: Text(

                            '$nombre - $especialidad',

                            overflow: TextOverflow.ellipsis,

                          ),

                        );

                      }).toList(),

                      onChanged: ocupada

                          ? null

                          : (valor) {

                              setState(() {

                                _profesionalSeleccionado = valor;

                              });

                            },

                    ),

                    if (profesionales.isEmpty) ...[

                      const SizedBox(height: 12),

                      const Text(

                        'Todavía no hay profesionales disponibles.',

                        style: TextStyle(color: Colors.orange),

                      ),

                    ],

                    const SizedBox(height: 28),

                    Card(

                      color: Colors.white,

                      child: Padding(

                        padding: const EdgeInsets.all(16),

                        child: Column(

                          crossAxisAlignment: CrossAxisAlignment.stretch,

                          children: [

                            const Text(

                              'Fotografía clínica',

                              textAlign: TextAlign.center,

                              style: TextStyle(

                                fontSize: 18,

                                fontWeight: FontWeight.bold,

                              ),

                            ),

                            const SizedBox(height: 15),

                            Container(

                              height: 250,

                              decoration: BoxDecoration(

                                color: const Color(0xFFEAF6F4),

                                borderRadius: BorderRadius.circular(12),

                              ),

                              child: _bytesImagen == null

                                  ? const Column(

                                      mainAxisAlignment:

                                          MainAxisAlignment.center,

                                      children: [

                                        Icon(

                                          Icons.add_photo_alternate_outlined,

                                          size: 70,

                                          color: verde,

                                        ),

                                        SizedBox(height: 12),

                                        Text(

                                          'Ninguna fotografía seleccionada',

                                          textAlign: TextAlign.center,

                                        ),

                                      ],

                                    )

                                  : ClipRRect(

                                      borderRadius: BorderRadius.circular(12),

                                      child: Image.memory(

                                        _bytesImagen!,

                                        fit: BoxFit.contain,

                                        width: double.infinity,

                                      ),

                                    ),

                            ),

                            const SizedBox(height: 16),

                            ElevatedButton.icon(

                              onPressed: ocupada

                                  ? null

                                  : _mostrarOpcionesImagen,

                              icon: const Icon(Icons.add_a_photo_outlined),

                              label: Text(

                                _imagen == null

                                    ? 'Seleccionar fotografía'

                                    : 'Cambiar fotografía',

                              ),

                              style: ElevatedButton.styleFrom(

                                backgroundColor: verde,

                                foregroundColor: Colors.white,

                                padding: const EdgeInsets.symmetric(

                                  vertical: 14,

                                ),

                              ),

                            ),

                            if (_imagen != null) ...[

                              const SizedBox(height: 10),

                              OutlinedButton.icon(

                                onPressed: ocupada ? null : _quitarImagen,

                                icon: const Icon(Icons.delete_outline),

                                label: const Text('Quitar fotografía'),

                              ),

                            ],

                            if (_seleccionandoImagen) ...[

                              const SizedBox(height: 12),

                              const Center(child: CircularProgressIndicator()),

                            ],

                            const SizedBox(height: 12),

                            const Text(

                              'La fotografía se enviará al almacenamiento privado '

                              'cuando crees la solicitud.',

                              textAlign: TextAlign.center,

                              style: TextStyle(

                                color: Colors.deepOrange,

                                fontSize: 12,

                              ),

                            ),

                            const SizedBox(height: 8),

                            const Text(

                              'Para las pruebas utiliza imágenes '

                              'ficticias o autorizadas. '

                              'Evita rostros y datos personales.',

                              textAlign: TextAlign.center,

                              style: TextStyle(

                                color: Colors.black54,

                                fontSize: 12,

                              ),

                            ),

                          ],

                        ),

                      ),

                    ),

                    const SizedBox(height: 28),

                    ElevatedButton.icon(

                      onPressed: ocupada || !seleccionValida

                          ? null

                          : _crearSolicitud,

                      icon: _guardando

                          ? const SizedBox(

                              width: 18,

                              height: 18,

                              child: CircularProgressIndicator(

                                strokeWidth: 2,

                                color: Colors.white,

                              ),

                            )

                          : const Icon(Icons.send_outlined),

                      label: Text(

                        _guardando

                            ? 'Enviando...'

                            : 'Crear solicitud',

                      ),

                      style: ElevatedButton.styleFrom(

                        backgroundColor: verde,

                        foregroundColor: Colors.white,

                        padding: const EdgeInsets.symmetric(vertical: 16),

                      ),

                    ),

                  ],

                ),

              ),

            ),

          );

        },

      ),

    );

  }

}
