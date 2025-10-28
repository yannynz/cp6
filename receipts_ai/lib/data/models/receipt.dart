import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum ReceiptCategory {
  alimentacao,
  transporte,
  lazer,
  saude,
  contas,
  outros,
}

extension ReceiptCategoryX on ReceiptCategory {
  String get label {
    switch (this) {
      case ReceiptCategory.alimentacao:
        return 'Alimentação';
      case ReceiptCategory.transporte:
        return 'Transporte';
      case ReceiptCategory.lazer:
        return 'Lazer';
      case ReceiptCategory.saude:
        return 'Saúde';
      case ReceiptCategory.contas:
        return 'Contas';
      case ReceiptCategory.outros:
        return 'Outros';
    }
  }

  static ReceiptCategory fromRaw(String raw) {
    return ReceiptCategory.values.firstWhere(
      (category) => category.name == raw,
      orElse: () => ReceiptCategory.outros,
    );
  }
}

class Receipt extends Equatable {
  const Receipt({
    required this.id,
    required this.userId,
    required this.store,
    required this.total,
    required this.category,
    required this.ts,
    required this.rawDate,
    required this.imageUrl,
    required this.createdAt,
  });

  factory Receipt.fromMap(Map<String, dynamic> map, {required String id}) {
    return Receipt(
      id: id,
      userId: map['userId'] as String? ?? '',
      store: map['store'] as String? ?? '',
      total: (map['total'] as num?)?.toDouble() ?? 0,
      category: ReceiptCategoryX.fromRaw(map['category'] as String? ?? ''),
      ts: _parseDate(map['ts']) ?? DateTime.now(),
      rawDate: map['rawDate'] as String?,
      imageUrl: map['imageUrl'] as String? ?? '',
      createdAt: _parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'store': store,
      'total': total,
      'category': category.name,
      'ts': ts.toIso8601String(),
      'rawDate': rawDate,
      'imageUrl': imageUrl,
    };
  }

  final String id;
  final String userId;
  final String store;
  final double total;
  final ReceiptCategory category;
  final DateTime ts;
  final String? rawDate;
  final String imageUrl;
  final DateTime? createdAt;

  Receipt copyWith({
    String? id,
    String? userId,
    String? store,
    double? total,
    ReceiptCategory? category,
    DateTime? ts,
    String? rawDate,
    String? imageUrl,
    DateTime? createdAt,
  }) {
    return Receipt(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      store: store ?? this.store,
      total: total ?? this.total,
      category: category ?? this.category,
      ts: ts ?? this.ts,
      rawDate: rawDate ?? this.rawDate,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        store,
        total,
        category,
        ts,
        rawDate,
        imageUrl,
        createdAt,
      ];
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}
