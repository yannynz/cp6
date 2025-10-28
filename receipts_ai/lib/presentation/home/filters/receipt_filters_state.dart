import 'package:equatable/equatable.dart';

import '../../../data/models/models.dart';

enum ReceiptDateFilter { thisMonth, last30Days, custom }

class ReceiptFiltersState extends Equatable {
  const ReceiptFiltersState({
    this.searchTerm = '',
    this.selectedCategories = const {},
    this.dateFilter = ReceiptDateFilter.thisMonth,
    this.customStart,
    this.customEnd,
  });

  final String searchTerm;
  final Set<ReceiptCategory> selectedCategories;
  final ReceiptDateFilter dateFilter;
  final DateTime? customStart;
  final DateTime? customEnd;

  ReceiptFiltersState copyWith({
    String? searchTerm,
    Set<ReceiptCategory>? selectedCategories,
    ReceiptDateFilter? dateFilter,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    return ReceiptFiltersState(
      searchTerm: searchTerm ?? this.searchTerm,
      selectedCategories: selectedCategories ?? this.selectedCategories,
      dateFilter: dateFilter ?? this.dateFilter,
      customStart: customStart ?? this.customStart,
      customEnd: customEnd ?? this.customEnd,
    );
  }

  @override
  List<Object?> get props => [
        searchTerm,
        selectedCategories,
        dateFilter,
        customStart,
        customEnd,
      ];
}
