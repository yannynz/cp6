import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/errors.dart';
import '../../data/models/models.dart';
import '../../providers/auth_providers.dart';
import '../../providers/filter_providers.dart';
import '../../providers/home_providers.dart';
import '../chat/chat_page.dart';
import '../scanner/scanner_page.dart';
import 'receipt_detail_page.dart';
import 'filters/filters_section.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final receiptsAsync = ref.watch(filteredReceiptsProvider);
    final insightsAsync = ref.watch(insightsSummaryProvider);
    final categoryTotals = ref.watch(currentMonthTotalsProvider);
    final currencyFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipts AI'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const ChatPage()),
            ),
            tooltip: 'Chat financeiro',
            icon: const Icon(Icons.chat_bubble_outline_rounded),
          ),
          IconButton(
            onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
            tooltip: 'Sair',
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const ScannerPage()),
        ),
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text('Novo recibo'),
      ),
      body: ref.watch(receiptListProvider).when(
        data: (_) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(receiptListProvider);
            ref.invalidate(insightsSummaryProvider);
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FiltersSection(receiptsCount: receiptsAsync.length),
              const SizedBox(height: 16),
              _ReceiptList(
                receipts: receiptsAsync,
                currencyFormat: currencyFormat,
              ),
              _MonthlyLimitCard(totals: categoryTotals, currencyFormat: currencyFormat),
              const SizedBox(height: 16),
              _InsightsCard(insightsAsync: insightsAsync),
              const SizedBox(height: 16),
              _CategoryChart(totals: categoryTotals, currencyFormat: currencyFormat),
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorState(error: error),
      ),
    );
  }
}

class _InsightsCard extends StatelessWidget {
  const _InsightsCard({required this.insightsAsync});

  final AsyncValue<InsightSummary> insightsAsync;

  @override
  Widget build(BuildContext context) {
    return insightsAsync.when(
      data: (insights) {
        if (insights.points.isEmpty && insights.recommendation.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Capture seus primeiros recibos para receber insights personalizados.',
              ),
            ),
          );
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.tips_and_updates_rounded),
                    SizedBox(width: 8),
                    Text(
                      'Insights do mês',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...insights.points.map(
                  (point) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• '),
                        Expanded(child: Text(point)),
                      ],
                    ),
                  ),
                ),
                if (insights.recommendation.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    insights.recommendation,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (error, _) {
        String message;
        if (error is AppException) {
          message = error.message;
        } else {
          message = 'Não foi possível gerar insights.';
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Falha ao gerar insights',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(message),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CategoryChart extends StatelessWidget {
  const _CategoryChart({
    required this.totals,
    required this.currencyFormat,
  });

  final Map<ReceiptCategory, double> totals;
  final NumberFormat currencyFormat;

  @override
  Widget build(BuildContext context) {
    final hasData = totals.values.any((value) => value > 0);
    if (!hasData) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Sem dados suficientes para o gráfico deste mês.'),
        ),
      );
    }

    final barGroups = <BarChartGroupData>[];
    var index = 0;
    for (final category in ReceiptCategory.values) {
      final value = totals[category] ?? 0;
      barGroups.add(
        BarChartGroupData(
          x: index,
          barRods: [
            BarChartRodData(
              toY: value,
              width: 18,
              borderRadius: BorderRadius.circular(6),
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      );
      index++;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gastos por categoria (mês atual)',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 220,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: _chartInterval(totals.values),
                        getTitlesWidget: (value, meta) => Text(currencyFormat.format(value)),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= ReceiptCategory.values.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              ReceiptCategory.values[idx].label,
                              style: const TextStyle(fontSize: 11),
                            ),
                          );
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: barGroups,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _chartInterval(Iterable<double> values) {
    final maxValue = values.fold<double>(0, (previous, element) => element > previous ? element : previous);
    if (maxValue <= 0) return 100;
    final rawInterval = maxValue / 4;
    if (rawInterval <= 50) return 50;
    if (rawInterval <= 100) return 100;
    return (rawInterval / 100).ceil() * 100;
  }
}

class _ReceiptList extends StatelessWidget {
  const _ReceiptList({
    required this.receipts,
    required this.currencyFormat,
  });

  final List<Receipt> receipts;
  final NumberFormat currencyFormat;

  @override
  Widget build(BuildContext context) {
    if (receipts.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Nenhum recibo salvo ainda. Capture um para começar.'),
        ),
      );
    }

    final sorted = [...receipts]
      ..sort((a, b) {
        final aDate = a.createdAt ?? a.ts;
        final bDate = b.createdAt ?? b.ts;
        return bDate.compareTo(aDate);
      });

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: sorted.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final receipt = sorted[index];
          final subtitle = receipt.ts;
          return ListTile(
            leading: CircleAvatar(
              child: Text(receipt.category.name.substring(0, 1).toUpperCase()),
            ),
            title: Text(receipt.store.isEmpty ? 'Estabelecimento não informado' : receipt.store),
            subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(subtitle)),
            trailing: Text(currencyFormat.format(receipt.total)),
            onTap: () async {
              final result = await Navigator.of(context).push<ReceiptDetailResult>(
                MaterialPageRoute(
                  builder: (_) => ReceiptDetailPage(receipt: receipt),
                ),
              );
              if (!context.mounted) return;
              if (result == ReceiptDetailResult.deleted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(content: Text('Recibo removido.')),
                  );
              }
            },
          );
        },
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final message = switch (error) {
      AppException(:final message) => message,
      _ => 'Ocorreu um erro ao carregar os recibos.',
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyLimitCard extends StatelessWidget {
  const _MonthlyLimitCard({
    required this.totals,
    required this.currencyFormat,
  });

  final Map<ReceiptCategory, double> totals;
  final NumberFormat currencyFormat;

  @override
  Widget build(BuildContext context) {
    final totalSpent = totals.values.fold<double>(0, (sum, value) => sum + value);
    final limit = AppConstants.monthlySpendingLimit;
    final exceeded = totalSpent >= limit;

    return Card(
      color: exceeded
          ? Theme.of(context).colorScheme.errorContainer
          : Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  exceeded ? Icons.warning_amber_rounded : Icons.flag_rounded,
                  color: exceeded
                      ? Theme.of(context).colorScheme.onErrorContainer
                      : Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Limite mensal',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: exceeded
                        ? Theme.of(context).colorScheme.onErrorContainer
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Gasto atual: ${currencyFormat.format(totalSpent)} / ${currencyFormat.format(limit)}',
              style: TextStyle(
                color: exceeded
                    ? Theme.of(context).colorScheme.onErrorContainer
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (totalSpent / limit).clamp(0, 1).toDouble(),
              backgroundColor: exceeded
                  ? Theme.of(context)
                      .colorScheme
                      .onErrorContainer
                      .withValues(alpha: 0.2)
                  : null,
              color: exceeded
                  ? Theme.of(context).colorScheme.onErrorContainer
                  : Theme.of(context).colorScheme.primary,
            ),
            if (exceeded) ...[
              const SizedBox(height: 12),
              Text(
                'Você ultrapassou o limite definido para este mês. Considere ajustar seus gastos.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
