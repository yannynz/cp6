import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/usecases/usecases.dart';
import 'firebase_providers.dart';

final extractReceiptUseCaseProvider = Provider<ExtractReceiptUseCase>((ref) {
  final aiService = ref.watch(aiServiceProvider);
  return ExtractReceiptUseCase(aiService.extractReceipt);
});

final saveReceiptUseCaseProvider = Provider<SaveReceiptUseCase>((ref) {
  final receiptRepo = ref.watch(receiptRepositoryProvider);
  final storageRepo = ref.watch(storageRepositoryProvider);
  return SaveReceiptUseCase(
    receiptRepository: receiptRepo,
    storageRepository: storageRepo,
  );
});

final buildInsightsUseCaseProvider = Provider<BuildInsightsUseCase>((ref) {
  final aiService = ref.watch(aiServiceProvider);
  return BuildInsightsUseCase(aiService.generateInsights);
});

final updateReceiptUseCaseProvider = Provider<UpdateReceiptUseCase>((ref) {
  final receiptRepo = ref.watch(receiptRepositoryProvider);
  final storageRepo = ref.watch(storageRepositoryProvider);
  return UpdateReceiptUseCase(
    receiptRepository: receiptRepo,
    storageRepository: storageRepo,
  );
});

final deleteReceiptUseCaseProvider = Provider<DeleteReceiptUseCase>((ref) {
  final receiptRepo = ref.watch(receiptRepositoryProvider);
  final storageRepo = ref.watch(storageRepositoryProvider);
  return DeleteReceiptUseCase(
    receiptRepository: receiptRepo,
    storageRepository: storageRepo,
  );
});
