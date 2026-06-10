import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/models/tarefa_model.dart';
import '../../auth/data/auth_repository.dart';
import '../data/tarefa_repository.dart';

class TarefaListScreen extends StatefulWidget {
  const TarefaListScreen({super.key});

  @override
  State<TarefaListScreen> createState() => _TarefaListScreenState();
}

class _TarefaListScreenState extends State<TarefaListScreen> {
  final _tarefaRepository = TarefaRepository();
  final _authRepository = AuthRepository();

  Future<void> _handleLogout() async {
    try {
      await _authRepository.signOut();
    } catch (_) {
      // Even if Google sign-out fails, the Firebase session is closed below.
    }
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  Future<bool> _confirmDelete(TarefaModel tarefa) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir tarefa', style: AppTextStyles.h3),
        content: Text(
          'Deseja excluir "${tarefa.titulo}"? Esta ação não pode ser desfeita.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar', style: AppTextStyles.buttonSecondary),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Excluir',
              style: AppTextStyles.buttonSecondary
                  .copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _handleDelete(TarefaModel tarefa) async {
    try {
      await _tarefaRepository.delete(tarefa.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Tarefa excluída.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white),
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao excluir a tarefa. Tente novamente.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = _authRepository.currentUser?.email ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Minhas Tarefas', style: AppTextStyles.h3),
            Text(
              userEmail,
              style: AppTextStyles.caption,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.textSecondary),
            tooltip: 'Sair',
            onPressed: _handleLogout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.pushNamed(context, AppRoutes.tarefaForm),
        child: const Icon(Icons.add, color: AppColors.white),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _tarefaRepository.watchAll(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 48, color: AppColors.error),
                    const SizedBox(height: 12),
                    Text(
                      'Erro ao carregar as tarefas.\n${snapshot.error}',
                      style: AppTextStyles.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.task_alt, size: 64, color: AppColors.textHint),
                  SizedBox(height: 16),
                  Text('Nenhuma tarefa ainda', style: AppTextStyles.h3),
                  SizedBox(height: 8),
                  Text(
                    'Toque em + para criar sua primeira tarefa.',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final tarefa = TarefaModel.fromDocument(docs[index]);

              return Dismissible(
                key: ValueKey(tarefa.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => _confirmDelete(tarefa),
                onDismissed: (_) => _handleDelete(tarefa),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.delete_outline,
                      color: AppColors.white),
                ),
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.tarefaForm,
                      arguments: tarefa,
                    ),
                    title: Text(tarefa.titulo, style: AppTextStyles.h3),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(tarefa.descricao,
                            style: AppTextStyles.bodyMedium),
                        const SizedBox(height: 8),
                        Text('Criado por: ${tarefa.criadoPor}',
                            style: AppTextStyles.caption),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right,
                        color: AppColors.textHint),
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
