import 'dart:typed_data';

import '../../core/result.dart';
import '../../data/models/models.dart';

class ExtractReceiptUseCase {
  ExtractReceiptUseCase(this._extract);

  final Future<Result<ReceiptExtraction>> Function(Uint8List) _extract;

  Future<Result<ReceiptExtraction>> call(Uint8List bytes) async {
    final result = await _extract(bytes);
    return result.fold(
      onSuccess: (extraction) => Success(extraction),
      onFailure: (error) => Failure(error),
    );
  }
}
