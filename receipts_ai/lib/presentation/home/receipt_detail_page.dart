import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../data/models/models.dart';
import '../../domain/usecases/usecases.dart';
import '../../providers/usecase_providers.dart';

enum ReceiptDetailResult { deleted }

class ReceiptDetailPage extends ConsumerStatefulWidget {
  const ReceiptDetailPage({super.key, required this.receipt});

  final Receipt receipt;

  @override
  ConsumerState<ReceiptDetailPage> createState() => _ReceiptDetailPageState();
}

class _ReceiptDetailPageState extends ConsumerState<ReceiptDetailPage> {
  late Receipt _receipt;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _receipt = widget.receipt;
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes do recibo'),
        actions: [
          IconButton(
            onPressed: _isDeleting ? null : _confirmDelete,
            icon: _isDeleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline_rounded),
            tooltip: 'Excluir recibo',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              _receipt.imageUrl,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 220,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                alignment: Alignment.center,
                child: const Text('Imagem não disponível'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow(label: 'Estabelecimento', value: _receipt.store.isEmpty ? 'Não informado' : _receipt.store),
                  _DetailRow(label: 'Total', value: currencyFormat.format(_receipt.total)),
                  _DetailRow(label: 'Categoria', value: _receipt.category.label),
                  _DetailRow(label: 'Data (ISO 8601)', value: _receipt.ts.toIso8601String()),
                  if (_receipt.rawDate?.isNotEmpty == true)
                    _DetailRow(label: 'Data original', value: _receipt.rawDate!),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _openEditSheet(context),
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Editar dados'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir recibo'),
        content: const Text('Tem certeza que deseja remover este recibo? Esta ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
    });

    final deleteUseCase = ref.read(deleteReceiptUseCaseProvider);
    final result = await deleteUseCase(
      DeleteReceiptParams(
        receiptId: _receipt.id,
        imageUrl: _receipt.imageUrl,
      ),
    );

    if (!mounted) return;

    setState(() {
      _isDeleting = false;
    });

    result.fold(
      onSuccess: (_) {
        Navigator.of(context).pop(ReceiptDetailResult.deleted);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recibo removido com sucesso.')),
        );
      },
      onFailure: (error) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.message)));
      },
    );
  }

  Future<void> _openEditSheet(BuildContext ctx) async {
    final storeController = TextEditingController(text: _receipt.store);
    final totalController = TextEditingController(text: _receipt.total.toStringAsFixed(2));
    final rawDateController = TextEditingController(text: _receipt.rawDate ?? '');
    ReceiptCategory selectedCategory = _receipt.category;
    DateTime selectedDate = _receipt.ts;
    Uint8List? newImageBytes;
    bool isSaving = false;
    final formKey = GlobalKey<FormState>();
    final picker = ImagePicker();

    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> pick(ImageSource source) async {
              final file = await picker.pickImage(source: source);
              if (file == null) return;
              final bytes = await file.readAsBytes();
              setModalState(() {
                newImageBytes = bytes;
              });
            }

            Future<void> pickDate() async {
              final date = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime(2015),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date == null) return;
              if (!context.mounted) return;
              final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(selectedDate),
              );
              if (time == null) return;
              if (!context.mounted) return;
              setModalState(() {
                selectedDate = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  time.hour,
                  time.minute,
                );
              });
            }

            Future<void> submit() async {
              if (!formKey.currentState!.validate()) {
                return;
              }
              final normalizedTotal = totalController.text.trim().replaceAll(',', '.');
              final total = double.tryParse(normalizedTotal);
              if (total == null) {
                ScaffoldMessenger.of(ctx)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(const SnackBar(content: Text('Informe um total válido.')));
                return;
              }

              setModalState(() {
                isSaving = true;
              });

              final updateUseCase = ref.read(updateReceiptUseCaseProvider);
              final result = await updateUseCase(
                UpdateReceiptParams(
                  original: _receipt,
                  store: storeController.text.trim(),
                  total: total,
                  category: selectedCategory,
                  ts: selectedDate,
                  rawDate: rawDateController.text.trim().isEmpty
                      ? null
                      : rawDateController.text.trim(),
                  imageBytes: newImageBytes,
                ),
              );

              if (!mounted) return;

              await result.fold(
                onSuccess: (updated) async {
                  setState(() {
                    _receipt = updated;
                  });
                  Navigator.of(context).pop(true);
                  ScaffoldMessenger.of(ctx)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(const SnackBar(content: Text('Recibo atualizado com sucesso.')));
                },
                onFailure: (error) async {
                  setModalState(() {
                    isSaving = false;
                  });
                  ScaffoldMessenger.of(ctx)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text(error.message)));
                },
              );
            }

            final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

            return Padding(
              padding: EdgeInsets.only(bottom: bottomPadding),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Editar recibo',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: isSaving ? null : () => pick(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera_rounded),
                            tooltip: 'Trocar foto (câmera)',
                          ),
                          IconButton(
                            onPressed: isSaving ? null : () => pick(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_rounded),
                            tooltip: 'Trocar foto (galeria)',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (newImageBytes != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            newImageBytes!,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            _receipt.imageUrl,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              height: 180,
                              color: Theme.of(context).colorScheme.surfaceContainerHighest,
                              alignment: Alignment.center,
                              child: const Text('Imagem não disponível'),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: storeController,
                        decoration: const InputDecoration(labelText: 'Estabelecimento'),
                        textCapitalization: TextCapitalization.words,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Informe o estabelecimento.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: totalController,
                        decoration: const InputDecoration(labelText: 'Total (R\$)'),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Informe o total.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<ReceiptCategory>(
                        initialValue: selectedCategory,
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
                                setModalState(() {
                                  selectedCategory = value;
                                });
                              },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: rawDateController,
                        decoration: const InputDecoration(labelText: 'Data original (opcional)'),
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Data e hora'),
                        subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(selectedDate)),
                        trailing: IconButton(
                          onPressed: isSaving ? null : pickDate,
                          icon: const Icon(Icons.edit_calendar_rounded),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: isSaving ? null : submit,
                          child: isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('Salvar alterações'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    storeController.dispose();
    totalController.dispose();
    rawDateController.dispose();
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(value, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
