import '../../core/errors.dart';
import '../../core/result.dart';
import '../../data/models/models.dart';
class BuildInsightsUseCase {
  BuildInsightsUseCase(this._generateInsights);

  final Future<Result<InsightSummary>> Function(Map<String, dynamic>)
      _generateInsights;

  Future<Result<InsightSummary>> call(List<Receipt> receipts) async {
    if (receipts.isEmpty) {
      return Success(InsightSummary.empty());
    }

    try {
      final payload = _buildPayload(receipts);
      final result = await _generateInsights(payload);
      return result.fold(
        onSuccess: (summary) => Success(summary),
        onFailure: (error) => Failure(error),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'insights/unknown',
          message: 'Não foi possível gerar insights no momento.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  Map<String, dynamic> _buildPayload(List<Receipt> receipts) {
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 60));

    final relevant = receipts
        .where((receipt) => receipt.ts.isAfter(cutoff))
        .toList()
      ..sort((a, b) => b.ts.compareTo(a.ts));

    final months = <String, Map<String, double>>{};
    final totalsByCategory = <String, double>{};
    double totalSpent = 0;

    for (final receipt in relevant) {
      final key = _monthKey(receipt.ts);
      final monthTotals = months.putIfAbsent(key, () => <String, double>{});
      final categoryKey = receipt.category.name;
      monthTotals[categoryKey] = _round(
        (monthTotals[categoryKey] ?? 0) + receipt.total,
      );
      totalsByCategory[categoryKey] = _round(
        (totalsByCategory[categoryKey] ?? 0) + receipt.total,
      );
      totalSpent += receipt.total;
    }

    final monthEntries = months.entries.map((entry) {
      final monthTotal = entry.value.values.fold<double>(0, (sum, value) => sum + value);
      return {
        'yearMonth': entry.key,
        'total': _round(monthTotal),
        'byCategory': entry.value,
      };
    }).toList()
      ..sort((a, b) => (b['yearMonth'] as String).compareTo(a['yearMonth'] as String));

    return {
      'generatedAt': now.toIso8601String(),
      'currency': 'BRL',
      'totalSpent': _round(totalSpent),
      'receiptCount': relevant.length,
      'months': monthEntries,
      'totalsByCategory': totalsByCategory,
      'latestReceipts': relevant.take(5).map((receipt) {
        return {
          'store': receipt.store,
          'total': receipt.total,
          'category': receipt.category.name,
          'ts': receipt.ts.toIso8601String(),
        };
      }).toList(),
    };
  }

  String _monthKey(DateTime date) => '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

  double _round(double value) {
    return (value * 100).roundToDouble() / 100;
  }
}
