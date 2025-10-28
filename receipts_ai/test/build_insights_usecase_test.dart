import 'package:flutter_test/flutter_test.dart';

import 'package:receipts_ai/core/result.dart';
import 'package:receipts_ai/data/models/models.dart';
import 'package:receipts_ai/domain/usecases/build_insights.dart';

void main() {
  test('build insights compila payload e retorna summary da IA', () async {
    final receipts = [
      Receipt(
        id: '1',
        userId: 'u1',
        store: 'Mercado',
        total: 150,
        category: ReceiptCategory.alimentacao,
        ts: DateTime.now(),
        rawDate: '10/10/2025',
        imageUrl: 'url',
        createdAt: DateTime.now(),
      ),
      Receipt(
        id: '2',
        userId: 'u1',
        store: 'Gasolina',
        total: 200,
        category: ReceiptCategory.transporte,
        ts: DateTime.now().subtract(const Duration(days: 10)),
        rawDate: '01/10/2025',
        imageUrl: 'url',
        createdAt: DateTime.now(),
      ),
    ];

    final usecase = BuildInsightsUseCase((_) async {
      return Success(
        InsightSummary(
          points: const ['Teste de insight'],
          recommendation: 'Revise seus gastos',
        ),
      );
    });

    final result = await usecase(receipts);

    result.fold(
      onSuccess: (summary) {
        expect(summary.points, isNotEmpty);
        expect(summary.recommendation, isNotEmpty);
      },
      onFailure: (_) => fail('Não deveria falhar'),
    );
  });
}
