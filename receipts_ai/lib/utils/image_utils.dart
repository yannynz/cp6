import 'dart:typed_data';

import 'package:image/image.dart' as img;

Future<Uint8List> compressImage(Uint8List bytes) async {
  final original = img.decodeImage(bytes);
  if (original == null) {
    return bytes;
  }

  const maxDimension = 1600;
  img.Image processed = original;

  if (original.width > maxDimension || original.height > maxDimension) {
    processed = img.copyResize(
      original,
      width: original.width > original.height ? maxDimension : null,
      height: original.height >= original.width ? maxDimension : null,
      interpolation: img.Interpolation.average,
    );
  }

  final compressed = img.encodeJpg(
    processed,
    quality: 85,
  );

  return Uint8List.fromList(compressed);
}
