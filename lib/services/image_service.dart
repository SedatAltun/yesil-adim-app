import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

class PickedPhoto {
  const PickedPhoto({
    required this.bytes,
    required this.originalBytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int originalBytes;
  final int width;
  final int height;

  int get sizeBytes => bytes.length;
}

class ImageService {
  ImageService._();

  static final ImagePicker _picker = ImagePicker();

  /// Picks an image and compresses it down to a few hundred KB at most.
  static Future<PickedPhoto?> pick(ImageSource source) async {
    final effectiveSource = !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.windows &&
            source == ImageSource.camera
        ? ImageSource.gallery
        : source;

    final picked = await _picker.pickImage(
      source: effectiveSource,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 90,
      requestFullMetadata: false,
    );
    if (picked == null) return null;

    final original = await picked.readAsBytes();
    final compressed = await _compress(original);

    return PickedPhoto(
      bytes: compressed,
      originalBytes: original.length,
      width: 0,
      height: 0,
    );
  }

  static Future<Uint8List> _compress(Uint8List input) async {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux)) {
      return input;
    }

    var result = input;

    Future<Uint8List> run(int width, int quality) {
      return FlutterImageCompress.compressWithList(
        input,
        minWidth: width,
        minHeight: width,
        quality: quality,
        format: CompressFormat.jpeg,
      );
    }

    try {
      result = await run(1280, 60);
      if (result.length > 350 * 1024) {
        result = await run(1000, 45);
      }
      if (result.length > 250 * 1024) {
        result = await run(820, 35);
      }
      if (result.length > 200 * 1024) {
        result = await run(700, 30);
      }
    } catch (error) {
      debugPrint('image compression failed: $error');
      return input;
    }

    return result.length < input.length ? result : input;
  }
}
