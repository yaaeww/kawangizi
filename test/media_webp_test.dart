import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:kawangizi_mobile/core/utils/media_image_helper.dart';

void main() {
  test('compressImageToWebpDataUri converts PNG/JPG to valid WebP data URI', () async {
    final source = img.Image(width: 1600, height: 900);
    img.fill(source, color: img.ColorRgb8(24, 83, 56));
    final pngBytes = Uint8List.fromList(img.encodePng(source));

    final dataUri = await compressImageToWebpDataUri(pngBytes, maxWidth: 1080, quality: 75);
    expect(dataUri.startsWith('data:image/webp;base64,'), isTrue);

    final decodedBytes = tryDecodeImageDataUri(dataUri);
    expect(decodedBytes, isNotNull);
    expect(String.fromCharCodes(decodedBytes!.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(decodedBytes.sublist(8, 12)), 'WEBP');

    final decodedWebp = img.decodeWebP(decodedBytes);
    expect(decodedWebp, isNotNull);
    expect(decodedWebp!.width, 1080);
  });
}
