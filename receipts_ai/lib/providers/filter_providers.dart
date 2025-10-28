import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/models.dart';
import '../presentation/home/filters/receipt_filters_state.dart';
import 'home_providers.dart';

final receiptFiltersProvider =
    StateProvider<ReceiptFiltersState>((ref) => const ReceiptFiltersState());

final filteredReceiptsProvider = Provider<List<Receipt>>((ref) {
  final receipts = ref.watch(receiptListProvider).maybeWhen(
        data: (data) => data,
        orElse: () => const <Receipt>[],
      );
  final filters = ref.watch(receiptFiltersProvider);

  return receipts.where((receipt) {
    final matchesSearch = filters.searchTerm.isEmpty ||
        receipt.store.toLowerCase().contains(filters.searchTerm.toLowerCase());

    final matchesCategory = filters.selectedCategories.isEmpty ||
        filters.selectedCategories.contains(receipt.category);

    final matchesDate = switch (filters.dateFilter) {
      ReceiptDateFilter.thisMonth => receipt.ts.year == DateTime.now().year &&
          receipt.ts.month == DateTime.now().month,
      ReceiptDateFilter.last30Days =>
          receipt.ts.isAfter(DateTime.now().subtract(const Duration(days: 30))),
      ReceiptDateFilter.custom => (filters.customStart == null ||
              receipt.ts.isAfter(filters.customStart!)) &&
          (filters.customEnd == null || receipt.ts.isBefore(filters.customEnd!)),
    };

    return matchesSearch && matchesCategory && matchesDate;
  }).toList();
});
