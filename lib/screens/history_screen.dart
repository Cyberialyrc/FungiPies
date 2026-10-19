
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  static const Color verde = Color(0xFF168B83);
  static const Color fondo = Color(0xFFF4FAF9);

  String _formatearFecha(dynamic valor) {
    if (valor is! Timestamp) {
      return 'Fecha no disponible';
    }

    final fecha = valor.toDate().toLocal();

    String dosDigitos(int n) => n.toString().padLeft(2, '0');

    return '${dosDigitos(fecha.day)}/${dosDigitos(fecha.month)}/${fecha.year} '
        '${dosDigitos(fecha.hour)}:${dosDigitos(fecha.minute)}';
  }

  double _puntaje(dynamic valor) {
    if (valor is num) {
      return valor.toDouble().clamp(0.0, 1.0).toDouble();
    }
    return 0.0;
  }

  Widget _barraPuntaje({
    required String nombre,
    required double valor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  nombre,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              Text(
                '${(valor * 100).toStringAsFixed(2)} %',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: verde,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: valor,
              minHeight: 10,
              backgroundColor: const Color(0xFFE4EAE9),
              valueColor: const AlwaysStoppedAnimation<Color>(verde),
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarDetalle(
    BuildContext context,
    Map<String, dynamic> datos,
  ) {
    final categoria =
        datos['categoria']?.toString() ?? 'Sin categoría';

    final dermatofitos = _puntaje(datos['dermatofitos']);
    final levaduras = _puntaje(datos['levaduras']);
    final otros = _puntaje(datos['otros']);

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.analytics_outlined, color: verde),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Detalle del análisis',
                  style: TextStyle(fontSize: 19),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Categoría clasificada',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 8),
                Text(
                  categoria,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: verde,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _formatearFecha(datos['fecha']),
                        style: const TextStyle(
                          color: Colors.black54,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32),
                const Text(
                  'Puntuaciones por categoría',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                _barraPuntaje(
                  nombre: 'Dermatofitos',
                  valor: dermatofitos,
                ),
                _barraPuntaje(
                  nombre: 'Levaduras',
                  valor: levaduras,
                ),
                _barraPuntaje(
                  nombre: 'Otros',
                  valor: otros,
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: fondo,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: verde,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Resultado experimental de inteligencia '
                          'artificial. Las puntuaciones no equivalen '
                          'a un diagnóstico médico ni a probabilidades '
                          'clínicas validadas.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Cerrar',
                style: TextStyle(color: verde),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null) {
      return Scaffold(
        backgroundColor: fondo,
        appBar: AppBar(
          title: const Text('Historial de análisis'),
          backgroundColor: verde,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text(
            'Debes iniciar sesión para consultar tu historial.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final consulta = FirebaseFirestore.instance
        .collection('usuarios')
        .doc(usuario.uid)
        .collection('analisis')
        .orderBy('fecha', descending: true);

    return Scaffold(
      backgroundColor: fondo,
      appBar: AppBar(
        title: const Text('Historial de análisis'),
        backgroundColor: verde,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: consulta.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 60,
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'No se pudo cargar el historial.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: verde),
            );
          }

          final documentos = snapshot.data!.docs;

          if (documentos.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.history,
                      size: 85,
                      color: verde,
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Aún no tienes análisis guardados',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Cuando analices una fotografía, '
                      'el resultado aparecerá aquí.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Icon(
                Icons.history_edu,
                size: 55,
                color: verde,
              ),
              const SizedBox(height: 12),
              const Text(
                'Mis análisis',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${documentos.length} resultados guardados',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 24),

              ...documentos.map((documento) {
                final datos = documento.data();

                final categoria =
                    datos['categoria']?.toString() ?? 'Sin categoría';

                final dermatofitos =
                    _puntaje(datos['dermatofitos']);
                final levaduras =
                    _puntaje(datos['levaduras']);
                final otros =
                    _puntaje(datos['otros']);

                final mayor = [
                  dermatofitos,
                  levaduras,
                  otros,
                ].reduce((a, b) => a > b ? a : b);

                return Card(
                  elevation: 2,
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _mostrarDetalle(context, datos),
                    child: Padding(
                      padding: const EdgeInsets.all(17),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2F3F0),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.analytics_outlined,
                              size: 28,
                              color: verde,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  categoria,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  _formatearFecha(datos['fecha']),
                                  style: const TextStyle(
                                    color: Colors.black54,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Puntuación más alta: '
                                  '${(mayor * 100).toStringAsFixed(2)} %',
                                  style: const TextStyle(
                                    color: verde,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 20),
              const Text(
                'Los resultados son orientativos y no '
                'sustituyen una evaluación médica profesional.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
