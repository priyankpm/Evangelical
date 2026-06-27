import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Resizes and compresses an image file to fit within specified dimensions while maintaining aspect ratio.
///
/// Scales down (never up) to fit within [maxWidth] x [maxHeight] bounds while preserving aspect ratio.
/// Output is always JPEG format with configurable quality.
///
/// Parameters:
///   - [imageFile]: Source image file to process
///   - [maxWidth]: Maximum width in pixels (default: 600)
///   - [maxHeight]: Maximum height in pixels (default: 600)
///   - [quality]: JPEG quality 10-100 (default: 80)
///
/// Returns: Compressed image file in JPEG format
///
/// Throws: [FileSystemException] if file cannot be read/written or format unsupported
Future<File> resizeAndCompressImageFile(
  File imageFile, {
  int maxWidth = 600,
  int maxHeight = 600,
  int quality = 80,
}) async {
  try {
    if (!await imageFile.exists()) {
      throw FileSystemException('Image file not found', imageFile.path);
    }

    final targetPath = _generateTargetPath(imageFile.path);

    final compressedXFile = await FlutterImageCompress.compressAndGetFile(
      imageFile.absolute.path,
      targetPath,
      minWidth: maxWidth,
      minHeight: maxHeight,
      quality: quality.clamp(10, 100),
      format: CompressFormat.jpeg,
    );

    if (compressedXFile == null) {
      throw FileSystemException('Compression failed', imageFile.path);
    }

    final compressedFile = File(compressedXFile.path);
    if (!await compressedFile.exists()) {
      throw FileSystemException('Compressed file not found', imageFile.path);
    }

    return compressedFile;
  } on UnsupportedError catch (e) {
    throw FileSystemException('Unsupported image format: $e', imageFile.path);
  } catch (e) {
    throw FileSystemException('Image compression error: $e', imageFile.path);
  }
}

/// Generates unique target path for compressed image with timestamp.
String _generateTargetPath(String sourcePath) {
  final dir = File(sourcePath).parent;
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  return '${dir.path}/compressed_$timestamp.jpg';
}
