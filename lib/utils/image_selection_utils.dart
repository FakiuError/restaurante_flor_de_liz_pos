import 'dart:io';

import 'package:image_picker/image_picker.dart';

class SelectedImage {
  final File file;
  final String name;
  final int sizeBytes;

  const SelectedImage({
    required this.file,
    required this.name,
    required this.sizeBytes,
  });

  String get formattedSize {
    final mb = sizeBytes / (1024 * 1024);
    if (mb >= 1) return '${mb.toStringAsFixed(mb >= 10 ? 1 : 2)} MB';
    final kb = sizeBytes / 1024;
    return '${kb.toStringAsFixed(1)} KB';
  }
}

class ImageSelectionException implements Exception {
  final String message;
  const ImageSelectionException(this.message);

  @override
  String toString() => message;
}

class ImageSelectionUtils {
  static const int maxBytes = 25 * 1024 * 1024;
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  static Future<SelectedImage?> pickSingleImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return null;

    final name = picked.name.trim().isEmpty
        ? picked.path.split(Platform.pathSeparator).last
        : picked.name.trim();
    final extension = name.contains('.') ? name.split('.').last.toLowerCase() : '';

    if (!allowedExtensions.contains(extension)) {
      throw const ImageSelectionException(
        'Formato no permitido. Selecciona una imagen JPG, PNG o WEBP.',
      );
    }

    final size = await picked.length();
    if (size <= 0) {
      throw const ImageSelectionException('La imagen seleccionada está vacía o no es válida.');
    }
    if (size > maxBytes) {
      throw const ImageSelectionException('La imagen no puede superar 25 MB.');
    }

    return SelectedImage(
      file: File(picked.path),
      name: name,
      sizeBytes: size,
    );
  }
}
