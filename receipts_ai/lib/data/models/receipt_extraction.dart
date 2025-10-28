import 'package:receipts_ai/data/models/receipt.dart';

class ReceiptExtraction {
  ReceiptExtraction({
    required this.store,
    required this.total,
    required this.category,
    required this.ts,
    this.rawDate,
  });

  factory ReceiptExtraction.fromMap(Map<String, dynamic> map) {
    return ReceiptExtraction(
      store: map['store'] as String? ?? '',
      total: (map['total'] as num?)?.toDouble() ?? 0,
      category: ReceiptCategoryX.fromRaw(map['category'] as String? ?? ''),
      ts: DateTime.tryParse(map['ts'] as String? ?? '') ?? DateTime.now(),
      rawDate: map['rawDate'] as String?,
    );
  }

  final String store;
  final double total;
  final ReceiptCategory category;
  final DateTime ts;
  final String? rawDate;

  Map<String, dynamic> toMap() => {
        'store': store,
        'total': total,
        'category': category.name,
        'ts': ts.toIso8601String(),
        'rawDate': rawDate,
      };

  Receipt toReceipt({
    required String id,
    required String userId,
    required String imageUrl,
    DateTime? createdAt,
  }) {
    return Receipt(
      id: id,
      userId: userId,
      store: store,
      total: total,
      category: category,
      ts: ts,
      rawDate: rawDate,
      imageUrl: imageUrl,
      createdAt: createdAt,
    );
  }
}
