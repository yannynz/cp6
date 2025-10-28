import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../core/errors.dart';
import '../../data/models/models.dart';

enum ScannerStatus {
  idle,
  extracting,
  editing,
  saving,
  success,
}

class ScannerState extends Equatable {
  const ScannerState({
    this.status = ScannerStatus.idle,
    this.imageBytes,
    this.extraction,
    this.error,
    this.successMessage,
  });

  final ScannerStatus status;
  final Uint8List? imageBytes;
  final ReceiptExtraction? extraction;
  final AppException? error;
  final String? successMessage;

  ScannerState copyWith({
    ScannerStatus? status,
    Uint8List? imageBytes,
    bool clearImageBytes = false,
    ReceiptExtraction? extraction,
    bool clearExtraction = false,
    AppException? error,
    bool clearError = false,
    String? successMessage,
    bool clearSuccessMessage = false,
  }) {
    return ScannerState(
      status: status ?? this.status,
      imageBytes: clearImageBytes
          ? null
          : imageBytes ?? this.imageBytes,
      extraction: clearExtraction
          ? null
          : extraction ?? this.extraction,
      error: clearError ? null : error ?? this.error,
      successMessage: clearSuccessMessage
          ? null
          : successMessage ?? this.successMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        imageBytes,
        extraction,
        error,
        successMessage,
      ];
}

ReceiptExtraction emptyExtraction() {
  return ReceiptExtraction(
    store: '',
    total: 0,
    category: ReceiptCategory.outros,
    ts: DateTime.now(),
    rawDate: null,
  );
}
