import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors.dart';
import '../data/models/models.dart';
import '../data/services/ai_service.dart';
import 'firebase_providers.dart';
import 'home_providers.dart';

final chatControllerProvider =
    StateNotifierProvider.autoDispose<ChatController, ChatState>((ref) {
  final aiService = ref.watch(aiServiceProvider);
  return ChatController(ref, aiService);
});

class ChatState {
  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.error,
  });

  final List<ChatMessage> messages;
  final bool isLoading;
  final AppException? error;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    AppException? error,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class ChatMessage {
  const ChatMessage({required this.text, required this.fromUser});

  final String text;
  final bool fromUser;
}

class ChatController extends StateNotifier<ChatState> {
  ChatController(this._ref, this._aiService) : super(const ChatState());

  final Ref _ref;
  final AiService _aiService;

  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.isLoading) {
      return;
    }

    state = state.copyWith(
      messages: [...state.messages, ChatMessage(text: trimmed, fromUser: true)],
      isLoading: true,
      clearError: true,
    );

    try {
      final receiptsAsync = _ref.read(receiptListProvider);
      final receipts = receiptsAsync.maybeWhen(
        data: (data) => data,
        orElse: () => const <Receipt>[],
      );

      final summary = _buildSummary(receipts);
      final result = await _aiService.chat(
        question: trimmed,
        spendingSummary: summary,
      );

      result.fold(
        onSuccess: (answer) {
          state = state.copyWith(
            messages: [...state.messages, ChatMessage(text: answer, fromUser: false)],
            isLoading: false,
          );
        },
        onFailure: (error) {
          state = state.copyWith(
            isLoading: false,
            error: error,
          );
        },
      );
    } catch (e, stack) {
      state = state.copyWith(
        isLoading: false,
        error: AppException(
          code: 'chat/unexpected',
          message: 'Não consegui responder agora. Tente novamente em instantes.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  Map<String, dynamic> _buildSummary(List<Receipt> receipts) {
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 60));
    final filtered = receipts.where((r) => r.ts.isAfter(cutoff)).toList()
      ..sort((a, b) => b.ts.compareTo(a.ts));

    final totalsByCategory = <String, double>{};
    double total = 0;

    for (final receipt in filtered) {
      totalsByCategory.update(
        receipt.category.name,
        (value) => value + receipt.total,
        ifAbsent: () => receipt.total,
      );
      total += receipt.total;
    }

    return {
      'generatedAt': now.toIso8601String(),
      'currency': 'BRL',
      'totalSpent': total,
      'receiptsLast60Days': filtered.length,
      'totalsByCategory': totalsByCategory,
    };
  }
}
