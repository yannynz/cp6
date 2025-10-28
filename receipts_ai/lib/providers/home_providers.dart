import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/models.dart';
import 'auth_providers.dart';
import 'firebase_providers.dart';
import 'usecase_providers.dart';

final receiptListProvider =
    StreamProvider.autoDispose<List<Receipt>>((ref) {
  final authState = ref.watch(authStateProvider);
  final repository = ref.watch(receiptRepositoryProvider);

  return authState.maybeWhen(
    data: (user) {
      if (user == null) {
        return Stream.value(const <Receipt>[]);
      }
      return repository.watchReceipts(userId: user.id, limit: 100);
    },
    orElse: () => Stream.value(const <Receipt>[]),
  );
});

final currentMonthTotalsProvider =
    Provider.autoDispose<Map<ReceiptCategory, double>>((ref) {
  final receipts = ref.watch(receiptListProvider).maybeWhen(
        data: (data) => data,
        orElse: () => const <Receipt>[],
      );

  final now = DateTime.now();
  final totals = <ReceiptCategory, double>{
    for (final category in ReceiptCategory.values) category: 0,
  };

  for (final receipt in receipts) {
    if (receipt.ts.year == now.year && receipt.ts.month == now.month) {
      totals[receipt.category] =
          (totals[receipt.category] ?? 0) + receipt.total;
    }
  }

  return totals;
});

final insightsSummaryProvider =
    FutureProvider.autoDispose<InsightSummary>((ref) async {
  final receiptsAsync = ref.watch(receiptListProvider);
  final receipts = receiptsAsync.maybeWhen(
    data: (data) => data,
    orElse: () => const <Receipt>[],
  );

  if (receipts.isEmpty) {
    return InsightSummary.empty();
  }

  final usecase = ref.watch(buildInsightsUseCaseProvider);
  final result = await usecase(receipts);

  return result.fold(
    onSuccess: (summary) => summary,
    onFailure: (error) => throw error,
  );
});
