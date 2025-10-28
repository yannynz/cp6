import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/models.dart';
import '../../../providers/filter_providers.dart';
import 'receipt_filters_state.dart';

class FiltersBottomSheet extends ConsumerStatefulWidget {
  const FiltersBottomSheet({super.key});

  @override
  ConsumerState<FiltersBottomSheet> createState() => _FiltersBottomSheetState();
}

class _FiltersBottomSheetState extends ConsumerState<FiltersBottomSheet> {
  late ReceiptFiltersState _state;

  @override
  void initState() {
    super.initState();
    _state = ref.read(receiptFiltersProvider);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Text('Filtros', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _state = const ReceiptFiltersState();
                    });
                  },
                  child: const Text('Limpar'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: TextEditingController(text: _state.searchTerm),
              decoration: const InputDecoration(labelText: 'Buscar por estabelecimento'),
              onChanged: (value) => setState(() {
                _state = _state.copyWith(searchTerm: value);
              }),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: ReceiptCategory.values
                  .map(
                    (category) => FilterChip(
                      label: Text(category.label),
                      selected: _state.selectedCategories.contains(category),
                      onSelected: (selected) {
                        setState(() {
                          final updated = Set<ReceiptCategory>.from(_state.selectedCategories);
                          if (selected) {
                            updated.add(category);
                          } else {
                            updated.remove(category);
                          }
                          _state = _state.copyWith(selectedCategories: updated);
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ReceiptDateFilter>(
              initialValue: _state.dateFilter,
              decoration: const InputDecoration(labelText: 'Período'),
              items: const [
                DropdownMenuItem(value: ReceiptDateFilter.thisMonth, child: Text('Este mês')),
                DropdownMenuItem(value: ReceiptDateFilter.last30Days, child: Text('Últimos 30 dias')),
                DropdownMenuItem(value: ReceiptDateFilter.custom, child: Text('Personalizado')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _state = _state.copyWith(dateFilter: value);
                });
              },
            ),
            if (_state.dateFilter == ReceiptDateFilter.custom)
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _state.customStart ?? DateTime.now().subtract(const Duration(days: 7)),
                          firstDate: DateTime(2015),
                          lastDate: DateTime.now(),
                        );
                        if (date != null) {
                          setState(() {
                            _state = _state.copyWith(customStart: date);
                          });
                        }
                      },
                      child: Text(
                        _state.customStart == null
                            ? 'Data inicial'
                            : 'Início: ${_state.customStart!.toString().split(' ').first}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _state.customEnd ?? DateTime.now(),
                          firstDate: DateTime(2015),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (date != null) {
                          setState(() {
                            _state = _state.copyWith(customEnd: date);
                          });
                        }
                      },
                      child: Text(
                        _state.customEnd == null
                            ? 'Data final'
                            : 'Fim: ${_state.customEnd!.toString().split(' ').first}',
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  ref.read(receiptFiltersProvider.notifier).state = _state;
                  Navigator.of(context).pop();
                },
                child: const Text('Aplicar filtros'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
