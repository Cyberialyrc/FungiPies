import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/fungi_model_service.dart';
import '../services/firestore_service.dart';
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});
  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}
class _AnalysisScreenState extends State<AnalysisScreen> {
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  final FungiModelService _modelo = FungiModelService();
  final FirestoreService _firestore = FirestoreService();
  XFile? _imagen;
  Uint8List? _bytesImagen;
  bool _cargando = false;
  bool _modeloListo = false;
  String? _errorModelo;
  ResultadoFungi? _resultado;
  String? _estadoGuardado;
  bool _guardadoCorrectamente = false;
  @override
  void initState() {
    super.initState();
    _iniciarModelo();
  }
  Future<void> _iniciarModelo() async {
    try {
      await _modelo.cargarModelo();
      if (!mounted) return;
      setState(() {
        _modeloListo = true;
        _errorModelo = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorModelo = e.toString();
        _modeloListo = false;
      });
    }
  }
  Future<void> _seleccionarImagen(ImageSource origen) async {
    if (_cargando) return;
    try {
      setState(() {
        _cargando = true;
      });
      final XFile? imagen = await _picker.pickImage(
        source: origen,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (imagen == null) return;
      final bytes = await imagen.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imagen = imagen;
        _bytesImagen = bytes;
        _resultado = null;
        _estadoGuardado = null;
        _guardadoCorrectamente = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al seleccionar imagen: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
    }
  }
  Future<void> _mostrarOpciones() async {
    await showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Tomar fotografía'),
                subtitle: const Text('Usar la cámara'),
                onTap: () {
                  Navigator.pop(context);
                  _seleccionarImagen(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Seleccionar de galería'),
                subtitle: const Text('Elegir una fotografía'),
                onTap: () {
                  Navigator.pop(context);
                  _seleccionarImagen(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }
  void _eliminarImagen() {
    if (_cargando) return;
    setState(() {
      _imagen = null;
      _bytesImagen = null;
      _resultado = null;
      _estadoGuardado = null;
      _guardadoCorrectamente = false;
    });
  }
  Future<void> _analizarImagen() async {
    if (_bytesImagen == null || _cargando || !_modeloListo) {
      return;
    }
    setState(() {
      _cargando = true;
      _resultado = null;
      _estadoGuardado = null;
      _guardadoCorrectamente = false;
    });
    try {
      final resultado = await _modelo.analizarImagen(
        _bytesImagen!,
      );
      if (!mounted) return;
      setState(() {
        _resultado = resultado;
        _estadoGuardado = 'Guardando resultado en el historial...';
      });
      // Las etiquetas se buscan sin distinguir mayúsculas y minúsculas.
      double puntuacion(String nombre) {
        for (final entrada in resultado.puntuaciones.entries) {
          if (entrada.key.toLowerCase() == nombre.toLowerCase()) {
            return entrada.value.toDouble();
          }
        }
        throw StateError('No se encontró la categoría: $nombre');
      }
      try {
        await _firestore.guardarAnalisis(
          categoria: resultado.clase,
          dermatofitos: puntuacion('Dermatofitos'),
          levaduras: puntuacion('Levaduras'),
          otros: puntuacion('Otros'),
        );
        if (!mounted) return;
        setState(() {
          _guardadoCorrectamente = true;
          _estadoGuardado = 'Resultado guardado en tu historial.';
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _guardadoCorrectamente = false;
          _estadoGuardado = 'No se pudo guardar en Firestore: $e';
        });
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al analizar imagen: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
    }
  }
  Widget _mostrarResultado(ResultadoFungi resultado) {
    return Card(
      color: Colors.white,
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.analytics_outlined,
              size: 48,
              color: Color(0xFF168B83),
            ),
            const SizedBox(height: 12),
            const Text(
              'Resultado del modelo',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              resultado.clase,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: Color(0xFF168B83),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Puntuaciones por categoría:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...resultado.puntuaciones.entries.map((entrada) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(entrada.key),
                    ),
                    Text(
                      entrada.value.toStringAsFixed(4),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 18),
            const Text(
              'Resultado experimental de clasificación '
              'por inteligencia artificial. '
              'No confirma una infección ni identifica '
              'por sí solo su causa clínica. '
              'Consulta con un profesional de salud.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }
  @override
  void dispose() {
    _scrollController.dispose();
    _modelo.cerrar();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      appBar: AppBar(
        title: const Text('Análisis de imagen'),
        backgroundColor: const Color(0xFF168B83),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.health_and_safety,
                  size: 70,
                  color: Color(0xFF168B83),
                ),
                const SizedBox(height: 15),
                const Text(
                  'Análisis de infecciones fúngicas',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Selecciona una fotografía clara de '
                  'la zona del pie que deseas analizar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 20),
                if (_errorModelo != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Error al cargar IA: $_errorModelo',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  )
                else if (!_modeloListo)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Cargando modelo de inteligencia artificial...',
                      textAlign: TextAlign.center,
                    ),
                  ),
                Container(
                  height: 300,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF168B83),
                      width: 1.5,
                    ),
                  ),
                  child: _bytesImagen == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 80,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 15),
                            Text(
                              'No se ha seleccionado una imagen',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            _bytesImagen!,
                            fit: BoxFit.contain,
                            width: double.infinity,
                          ),
                        ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _cargando ? null : _mostrarOpciones,
                    icon: const Icon(Icons.add_a_photo),
                    label: Text(
                      _imagen == null
                          ? 'Seleccionar fotografía'
                          : 'Cambiar fotografía',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF168B83),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                if (_imagen != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _cargando ? null : _eliminarImagen,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Eliminar fotografía'),
                  ),
                  const SizedBox(height: 15),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _cargando || !_modeloListo
                          ? null
                          : _analizarImagen,
                      icon: const Icon(Icons.psychology),
                      label: Text(
                        _cargando
                            ? 'Procesando imagen...'
                            : 'Analizar imagen',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF168B83),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
                if (_cargando) ...[
                  const SizedBox(height: 20),
                  const Center(
                    child: CircularProgressIndicator(),
                  ),
                ],
                if (_resultado != null) ...[
                  const SizedBox(height: 25),
                  _mostrarResultado(_resultado!),
                  if (_estadoGuardado != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _estadoGuardado!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _guardadoCorrectamente
                            ? const Color(0xFF168B83)
                            : Colors.deepOrange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 25),
                const Text(
                  'Recomendación: utiliza buena iluminación '
                  'y evita fotografías borrosas. '
                  'No incluyas rostros ni datos personales.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Esta herramienta no sustituye '
                  'el diagnóstico de un profesional de salud.',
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
}
