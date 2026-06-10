import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// CRUD for the `tarefas` collection.
/// Rule FIRESTORE_FIELDS: every write carries criado_por, usuario_logado
/// (both dynamic, from the authenticated user) and server timestamps.
class TarefaRepository {
  TarefaRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const String collectionPath = 'tarefas';

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(collectionPath);

  String get _currentEmail {
    final email = _auth.currentUser?.email;
    if (email == null || email.isEmpty) {
      throw StateError('Nenhum usuário autenticado. Faça login novamente.');
    }
    return email;
  }

  Future<void> create({
    required String titulo,
    required String descricao,
  }) async {
    final email = _currentEmail;
    await _collection.add(<String, dynamic>{
      'titulo': titulo.trim(),
      'descricao': descricao.trim(),
      'criado_por': email, // dynamic — rule FIRESTORE_FIELDS
      'usuario_logado': email, // dynamic — rule FIRESTORE_FIELDS
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchAll() {
    return _collection
        .where('criado_por', isEqualTo: _currentEmail)
        .orderBy('created_at', descending: true)
        .snapshots();
  }

  Future<void> update({
    required String docId,
    required String titulo,
    required String descricao,
  }) async {
    await _collection.doc(docId).update(<String, dynamic>{
      'titulo': titulo.trim(),
      'descricao': descricao.trim(),
      'usuario_logado': _currentEmail, // refreshed on every update
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(String docId) async {
    await _collection.doc(docId).delete();
  }
}
