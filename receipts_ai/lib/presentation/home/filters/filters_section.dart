import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/models.dart';
import '../../../providers/filter_providers.dart';
import 'filters_bottom_sheet.dart';
import 'receipt_filters_state.dart';

class FiltersSection extends ConsumerWidget {
  const FiltersSection({super.key, required this.receiptsCount});

  final int receiptsCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(receiptFiltersProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$receiptsCount recibo(s)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _describeFilters(filters),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _openFilters(context),
              icon: const Icon(Icons.filter_alt_outlined),
              tooltip: 'Filtrar',
            ),
          ],
        ),
      ),
    );
  }

  void _openFilters(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const FiltersBottomSheet(),
    );
  }

  String _describeFilters(ReceiptFiltersState filters) {
    final terms = <String>[];
    if (filters.searchTerm.isNotEmpty) {
      terms.add('busca: "${filters.searchTerm}"');
    }
    if (filters.selectedCategories.isNotEmpty) {
      terms.add('categorias: ${filters.selectedCategories.map((c) => c.label).join(', ')}');
    }
    switch (filters.dateFilter) {
      case ReceiptDateFilter.thisMonth:
        terms.add('este mês');
      case ReceiptDateFilter.last30Days:
        terms.add('últimos 30 dias');
      case ReceiptDateFilter.custom:
        terms.add(
          'entre ${filters.customStart?.toString().split(' ').first ?? '?'} e ${filters.customEnd?.toString().split(' ').first ?? '?'}',
        );
    }
    return terms.isEmpty ? 'Sem filtros aplicados' : terms.join(' • ');
  }
}
