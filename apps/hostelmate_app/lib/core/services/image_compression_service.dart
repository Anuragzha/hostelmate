import 'dart:convert';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

/// Spark-plan ($0/month) client-side image compressor.
/// Resizes images to at most 760px on the longest edge and iterates JPEG
/// quality `[68, 54, 42, 30]` to stay safely under 120 KB (`data:image/jpeg;base64,...`)
/// for direct Firestore storage without Blaze Storage billing.
class ImageCompressionService {
  const ImageCompressionService();

  static const int maxDimension = 760;
  static const int targetMaxBytes = 120 * 1024;
  static const int hardMaxChars = 230000;
  static const List<int> qualitySteps = [68, 54, 42, 30];

  String compressToDataUri(Uint8List rawBytes) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      if (rawBytes.length <= targetMaxBytes) {
        return 'data:image/jpeg;base64,${base64Encode(rawBytes)}';
      }
      throw ArgumentError('Unsupported or corrupted image file.');
    }

    var working = decoded;
    if (working.width > maxDimension || working.height > maxDimension) {
      if (working.width >= working.height) {
        working = img.copyResize(working, width: maxDimension);
      } else {
        working = img.copyResize(working, height: maxDimension);
      }
    }

    Uint8List bestBytes = Uint8List(0);
    for (final q in qualitySteps) {
      final encoded = Uint8List.fromList(img.encodeJpg(working, quality: q));
      bestBytes = encoded;
      if (encoded.length <= targetMaxBytes) {
        break;
      }
    }

    // If still above target, shrink dimensions once more at lowest quality.
    if (bestBytes.length > targetMaxBytes) {
      final smaller = img.copyResize(
        working,
        width: (working.width * 0.7).round().clamp(240, maxDimension),
      );
      bestBytes = Uint8List.fromList(img.encodeJpg(smaller, quality: 30));
    }

    final uri = 'data:image/jpeg;base64,${base64Encode(bestBytes)}';
    if (uri.length > hardMaxChars) {
      throw StateError('Image exceeds Spark-plan inline size budget.');
    }
    return uri;
  }
}
