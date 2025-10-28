import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/errors.dart';
import '../core/result.dart';
import '../data/models/models.dart';
import '../data/repositories/repositories.dart';
import '../domain/usecases/usecases.dart';
import '../presentation/scanner/scanner_state.dart';
import 'firebase_providers.dart';
import 'usecase_providers.dart';

final scannerControllerProvider =
    StateNotifierProvider.autoDispose<ScannerController, ScannerState>((ref) {
  final extractUseCase = ref.watch(extractReceiptUseCaseProvider);
  final saveUseCase = ref.watch(saveReceiptUseCaseProvider);
  final authRepository = ref.watch(authRepositoryProvider);
  return ScannerController(
    extractUseCase: extractUseCase,
    saveReceiptUseCase: saveUseCase,
    authRepository: authRepository,
  );
});

class ScannerController extends StateNotifier<ScannerState> {
  ScannerController({
    required this.extractUseCase,
    required this.saveReceiptUseCase,
    required this.authRepository,
  })  : _picker = ImagePicker(),
        super(const ScannerState());

  final ExtractReceiptUseCase extractUseCase;
  final SaveReceiptUseCase saveReceiptUseCase;
  final AuthRepository authRepository;
  final ImagePicker _picker;

  Future<void> pickFromCamera() async {
    await _pickImage(ImageSource.camera);
  }

  Future<void> pickFromGallery() async {
    await _pickImage(ImageSource.gallery);
  }

  Future<void> _pickImage(ImageSource source) async {
    state = state.copyWith(
      status: ScannerStatus.extracting,
      clearError: true,
      clearSuccessMessage: true,
    );

    try {
      final file = await _picker.pickImage(source: source);
      if (file == null) {
        state = const ScannerState();
        return;
      }

      final bytes = await file.readAsBytes();
      state = state.copyWith(
        status: ScannerStatus.extracting,
        imageBytes: bytes,
        clearExtraction: true,
      );

      final result = await extractUseCase(bytes);
      result.fold(
        onSuccess: (extraction) {
          state = state.copyWith(
            status: ScannerStatus.editing,
            extraction: extraction,
            clearError: true,
          );
        },
        onFailure: (error) {
          state = state.copyWith(
            status: ScannerStatus.editing,
            extraction: emptyExtraction(),
            error: error,
          );
        },
      );
    } catch (e, stack) {
      state = state.copyWith(
        status: ScannerStatus.idle,
        error: AppException(
          code: 'scanner/pick-image-failed',
          message: 'Falha ao obter imagem. Tente novamente.',
          cause: e,
          stackTrace: stack,
        ),
        clearImageBytes: true,
        clearExtraction: true,
      );
    }
  }

  Future<Result<Receipt>> saveReceipt({
    required String store,
    required double total,
    required ReceiptCategory category,
    required DateTime ts,
    String? rawDate,
  }) async {
    final user = authRepository.currentUser;
    final bytes = state.imageBytes;

    if (user == null || bytes == null) {
      final error = AppException(
        code: 'scanner/missing-data',
        message: 'Não foi possível salvar o recibo. Refaça a captura.',
      );
      state = state.copyWith(
        status: ScannerStatus.editing,
        error: error,
      );
      return Failure(error);
    }

    state = state.copyWith(
      status: ScannerStatus.saving,
      clearError: true,
      clearSuccessMessage: true,
    );

    final result = await saveReceiptUseCase(
      SaveReceiptParams(
        userId: user.id,
        store: store,
        total: total,
        category: category,
        ts: ts,
        rawDate: rawDate,
        imageBytes: bytes,
      ),
    );

    return result.fold(
      onSuccess: (receipt) {
        state = state.copyWith(
          status: ScannerStatus.success,
          clearImageBytes: true,
          clearExtraction: true,
          successMessage: 'Recibo salvo com sucesso! 🎉',
        );
        return Success(receipt);
      },
      onFailure: (error) {
        state = state.copyWith(
          status: ScannerStatus.editing,
          error: error,
        );
        return Failure(error);
      },
    );
  }

  void reset() {
    state = const ScannerState();
  }
}
