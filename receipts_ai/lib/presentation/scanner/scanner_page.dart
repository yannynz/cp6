import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/errors.dart';
import '../../core/result.dart';
import '../../data/models/models.dart';
import '../../providers/scanner_provider.dart';
import 'scanner_state.dart';

class ScannerPage extends ConsumerStatefulWidget {
  const ScannerPage({super.key});

  @override
  ConsumerState<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends ConsumerState<ScannerPage> {
  final _formKey = GlobalKey<FormState>();
  final _storeController = TextEditingController();
  final _totalController = TextEditingController();
  final _rawDateController = TextEditingController();
  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  ReceiptCategory _selectedCategory = ReceiptCategory.outros;
  DateTime _selectedDateTime = DateTime.now();

  @override
  void dispose() {
    _storeController.dispose();
    _totalController.dispose();
    _rawDateController.dispose();
    super.dispose();
  }

  void _onStateChanged(ScannerState? previous, ScannerState next) {
    if (next.status == ScannerStatus.editing && next.extraction != null) {
      final shouldPopulate = previous?.extraction != next.extraction;
      if (shouldPopulate) {
        _populateForm(next.extraction!);
      }
      if (next.error != null && next.error != previous?.error) {
        _showError(next.error!);
      }
    }

    if (next.status == ScannerStatus.success && previous?.status != ScannerStatus.success) {
      final message = next.successMessage ?? 'Recibo salvo com sucesso!';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        ref.read(scannerControllerProvider.notifier).reset();
        Navigator.of(context).pop(true);
      }
    }

    if (next.status == ScannerStatus.idle && next.error != null) {
      _showError(next.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ScannerState>(
      scannerControllerProvider,
      _onStateChanged,
    );
    final state = ref.watch(scannerControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Novo recibo'),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: switch (state.status) {
          ScannerStatus.idle => _buildIdle(context),
          ScannerStatus.extracting => _buildProcessing('Processando imagem...'),
          ScannerStatus.saving => _buildEditor(context, state, isSaving: true),
          ScannerStatus.editing => _buildEditor(context, state),
          ScannerStatus.success => _buildProcessing('Finalizando...'),
        },
      ),
    );
  }

  Widget _buildIdle(BuildContext context) {
    final controller = ref.read(scannerControllerProvider.notifier);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.receipt_long_rounded, size: 72),
            const SizedBox(height: 24),
            const Text(
              'Capture o cupom fiscal para extrair os dados automaticamente.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: controller.pickFromCamera,
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: const Text('Tirar foto'),
                ),
                OutlinedButton.icon(
                  onPressed: controller.pickFromGallery,
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Escolher imagem'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProcessing(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(message),
        ],
      ),
    );
  }

  Widget _buildEditor(BuildContext context, ScannerState state, {bool isSaving = false}) {
    final imageBytes = state.imageBytes;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              OutlinedButton.icon(
                onPressed: isSaving
                    ? null
                    : () => ref.read(scannerControllerProvider.notifier).pickFromCamera(),
                icon: const Icon(Icons.photo_camera_rounded),
                label: const Text('Trocar foto'),
              ),
              OutlinedButton.icon(
                onPressed: isSaving
                    ? null
                    : () => ref.read(scannerControllerProvider.notifier).pickFromGallery(),
                icon: const Icon(Icons.photo_library_rounded),
                label: const Text('Escolher outra'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (state.error != null)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'Não foi possível extrair todas as informações automaticamente. Ajuste os campos abaixo.\n${state.error!.message}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          if (imageBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                imageBytes,
                fit: BoxFit.cover,
              ),
            ),
          const SizedBox(height: 24),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _storeController,
                  decoration: const InputDecoration(labelText: 'Estabelecimento'),
                  textCapitalization: TextCapitalization.words,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o estabelecimento.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _totalController,
                  decoration: const InputDecoration(labelText: 'Total (R\$)'),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o total.';
                    }
                    final normalized = value.replaceAll(',', '.');
                    final parsed = double.tryParse(normalized);
                    if (parsed == null || parsed < 0) {
                      return 'Total inválido.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<ReceiptCategory>(
                  // ignore: deprecated_member_use
                  value: _selectedCategory,
                  decoration: const InputDecoration(labelText: 'Categoria'),
                  items: ReceiptCategory.values
                      .map(
                        (category) => DropdownMenuItem(
                          value: category,
                          child: Text(category.label),
                        ),
                      )
                      .toList(),
                  onChanged: isSaving
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() {
                            _selectedCategory = value;
                          });
                        },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _rawDateController,
                  decoration: const InputDecoration(
                    labelText: 'Data original no cupom (opcional)',
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Data e hora'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_dateFormat.format(_selectedDateTime)),
                      Text(
                        _selectedDateTime.toIso8601String(),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  trailing: isSaving
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.edit_calendar_rounded),
                          onPressed: _pickDateTime,
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: isSaving ? null : _handleSave,
                  child: isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Salvar recibo'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _populateForm(ReceiptExtraction extraction) {
    _storeController.text = extraction.store;
    _totalController.text = extraction.total > 0
        ? extraction.total.toStringAsFixed(2)
        : '';
    _rawDateController.text = extraction.rawDate ?? '';
    _selectedCategory = extraction.category;
    _selectedDateTime = extraction.ts;
    setState(() {});
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null) return;
    if (!mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (time == null) return;
    if (!mounted) return;

    setState(() {
      _selectedDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final totalText = _totalController.text.trim().replaceAll(',', '.');
    final total = double.tryParse(totalText);
    if (total == null) {
      _showError(
        AppException(
          code: 'scanner/invalid-total',
          message: 'Informe um valor numérico válido para o total.',
        ),
      );
      return;
    }

    final rawDate = _rawDateController.text.trim().isEmpty
        ? null
        : _rawDateController.text.trim();

    FocusScope.of(context).unfocus();

    final result = await ref.read(scannerControllerProvider.notifier).saveReceipt(
          store: _storeController.text.trim(),
          total: total,
          category: _selectedCategory,
          ts: _selectedDateTime,
          rawDate: rawDate,
        );

    if (!mounted) return;

    result.when(
      success: (_) {},
      failure: (error) => _showError(error),
    );
  }

  void _showError(AppException error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error.message)));
  }
}

extension ResultX<T> on Result<T> {
  void when({required void Function(T value) success, required void Function(AppException error) failure}) {
    if (this case Success<T>(:final value)) {
      success(value);
    } else {
      failure((this as Failure<T>).error);
    }
  }
}
