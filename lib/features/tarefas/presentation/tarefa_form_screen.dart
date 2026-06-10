import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/models/tarefa_model.dart';
import '../data/tarefa_repository.dart';

class TarefaFormScreen extends StatefulWidget {
  const TarefaFormScreen({super.key});

  @override
  State<TarefaFormScreen> createState() => _TarefaFormScreenState();
}

class _TarefaFormScreenState extends State<TarefaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _tarefaRepository = TarefaRepository();

  TarefaModel? _tarefa;
  bool _isLoading = false;
  bool _initialized = false;

  bool get _isEditMode => _tarefa != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)!.settings.arguments;
    if (args is TarefaModel) {
      _tarefa = args;
      _tituloController.text = args.titulo;
      _descricaoController.text = args.descricao;
    }
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);
    try {
      if (_isEditMode) {
        await _tarefaRepository.update(
          docId: _tarefa!.id,
          titulo: _tituloController.text,
          descricao: _descricaoController.text,
        );
      } else {
        await _tarefaRepository.create(
          titulo: _tituloController.text,
          descricao: _descricaoController.text,
        );
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode ? 'Tarefa atualizada!' : 'Tarefa criada!',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white),
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao salvar a tarefa. Tente novamente.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  String? _validateRequired(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel é obrigatório.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Editar Tarefa' : 'Nova Tarefa',
          style: AppTextStyles.h3,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _tituloController,
                  textInputAction: TextInputAction.next,
                  style: AppTextStyles.inputText,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    prefixIcon: Icon(Icons.title),
                  ),
                  validator: (v) => _validateRequired(v, 'Título'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descricaoController,
                  maxLines: 4,
                  textInputAction: TextInputAction.newline,
                  style: AppTextStyles.inputText,
                  decoration: const InputDecoration(
                    labelText: 'Descrição',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => _validateRequired(v, 'Descrição'),
                ),
                const SizedBox(height: 24),
                if (_isLoading)
                  const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                else
                  ElevatedButton(
                    onPressed: _handleSave,
                    child: Text(
                      _isEditMode ? 'Salvar alterações' : 'Criar tarefa',
                      style: AppTextStyles.button,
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
