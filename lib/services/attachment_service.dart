import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import '../models/attachment.dart';
import '../models/constants.dart';
import 'storage_service.dart';
import 'package:uuid/uuid.dart';

class AttachmentService {
  static const _uuid = Uuid();

  /// Processes a picked file: resizes images, enforces size limit, persists to storage.
  static Future<Attachment> processFile({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    if (bytes.length > AppConstants.maxFileSizeBytes) {
      throw Exception(
        '$fileName is bigger than ${_fmtSize(AppConstants.maxFileSizeBytes)}. '
        'Attach a PDF or a smaller copy instead.',
      );
    }

    String finalMime = mimeType.isNotEmpty ? mimeType : 'application/octet-stream';
    String finalName = fileName;
    Uint8List finalBytes = bytes;
    int w = 0;
    int h = 0;

    final isRasterImage = finalMime.startsWith('image/') &&
        !finalMime.contains('svg') &&
        !finalMime.contains('gif');

    if (isRasterImage) {
      try {
        final decoded = img.decodeImage(bytes);
        if (decoded != null) {
          w = decoded.width;
          h = decoded.height;
          final maxDim = AppConstants.maxImageDimension;
          final needsResize = w > maxDim || h > maxDim;
          final needsConvert = finalMime.contains('webp') || finalMime.contains('heic') || finalMime.contains('heif');
          final tooBig = bytes.length > 400 * 1024;

          if (needsResize || needsConvert || tooBig) {
            img.Image resized = decoded;
            if (needsResize) {
              resized = img.copyResize(decoded, width: w > h ? maxDim : -1, height: h > w ? maxDim : -1);
            }
            final jpegBytes = img.encodeJpg(resized, quality: 85);
            finalBytes = Uint8List.fromList(jpegBytes);
            finalMime = 'image/jpeg';
            w = resized.width;
            h = resized.height;
            final dotIdx = finalName.lastIndexOf('.');
            finalName = (dotIdx > 0 ? finalName.substring(0, dotIdx) : finalName) + '.jpg';
          }
        }
      } catch (e) {
        debugPrint('Image processing error: $e');
      }
    }

    final id = _uuid.v4();
    await StorageService.instance.saveFileBytes(id, finalBytes);

    return Attachment(
      id: id,
      name: finalName,
      type: finalMime,
      size: finalBytes.length,
      w: w,
      h: h,
      bytes: finalBytes,
    );
  }

  static String _fmtSize(int bytes) {
    if (bytes >= 1048576) return '${(bytes / 1048576).toStringAsFixed(0)} MB';
    if (bytes >= 1024) return '${(bytes / 1024).round()} KB';
    return '$bytes B';
  }
}
