import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore model for the `tarefas` collection.
/// Field names follow rule FIRESTORE_FIELDS (criado_por, usuario_logado, created_at).
class TarefaModel {
  final String id;
  final String titulo;
  final String descricao;
  final String criadoPor;
  final String usuarioLogado;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const TarefaModel({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.criadoPor,
    required this.usuarioLogado,
    this.createdAt,
    this.updatedAt,
  });

  factory TarefaModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? <String, dynamic>{};
    return TarefaModel.fromMap(doc.id, data);
  }

  factory TarefaModel.fromMap(String id, Map<String, dynamic> map) {
    return TarefaModel(
      id: id,
      titulo: map['titulo'] as String? ?? '',
      descricao: map['descricao'] as String? ?? '',
      criadoPor: map['criado_por'] as String? ?? '',
      usuarioLogado: map['usuario_logado'] as String? ?? '',
      createdAt: map['created_at'] as Timestamp?,
      updatedAt: map['updated_at'] as Timestamp?,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'titulo': titulo,
      'descricao': descricao,
      'criado_por': criadoPor,
      'usuario_logado': usuarioLogado,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
