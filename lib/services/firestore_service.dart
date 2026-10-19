import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _analisisUsuario() {
    final usuario = _auth.currentUser;

    if (usuario == null) {
      throw Exception('Debes iniciar sesión para guardar análisis.');
    }

    return _db.collection('usuarios').doc(usuario.uid).collection('analisis');
  }

  Future<String> guardarAnalisis({
    required String categoria,
    required double dermatofitos,
    required double levaduras,
    required double otros,
  }) async {
    final documento = await _analisisUsuario().add({
      'categoria': categoria,
      'dermatofitos': dermatofitos,
      'levaduras': levaduras,
      'otros': otros,
      'fecha': FieldValue.serverTimestamp(),
      'versionModelo': '1.0',
    });

    return documento.id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> obtenerHistorial() {
    return _analisisUsuario().orderBy('fecha', descending: true).snapshots();
  }

  Future<void> eliminarAnalisis(String id) async {
    await _analisisUsuario().doc(id).delete();
  }

  Future<String> crearCasoPendiente() async {
    final usuario = _auth.currentUser;

    if (usuario == null) {
      throw Exception('Debes iniciar sesión.');
    }

    final documento = await _db.collection('casos').add({
      'pacienteId': usuario.uid,
      'profesionalId': null,
      'estado': 'pendiente',
      'fechaCreacion': FieldValue.serverTimestamp(),
    });

    return documento.id;
  }
}
