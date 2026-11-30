import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

class _WebpCompressParams {
  const _WebpCompressParams({
    required this.bytes,
    required this.maxWidth,
    required this.quality,
  });

  final Uint8List bytes;
  final int maxWidth;
  final int quality;
}

Uint8List _encodeToWebpSync(_WebpCompressParams params) {
  final decoded = img.decodeImage(params.bytes);
  if (decoded == null) {
    throw const FormatException('Format gambar tidak didukung.');
  }

  final baked = img.bakeOrientation(decoded);
  final resized = baked.width > params.maxWidth
      ? img.copyResize(
          baked,
          width: params.maxWidth,
          interpolation: img.Interpolation.average,
        )
      : baked;

  return Uint8List.fromList(
    img.encodeWebP(
      resized,
      lossless: false,
      quality: params.quality,
      method: 4,
    ),
  );
}

/// Mengompres gambar format apapun (JPG, PNG, HEIC, BMP, GIF, WebP, dll.)
/// ke format WebP dengan lebar maksimum [maxWidth] agar ringan dan tidak lag
/// di Web maupun Android APK.
Future<Uint8List> compressImageToWebpBytes(
  Uint8List rawBytes, {
  int maxWidth = 1080,
  int quality = 75,
}) {
  return compute(
    _encodeToWebpSync,
    _WebpCompressParams(bytes: rawBytes, maxWidth: maxWidth, quality: quality),
  );
}

/// Mengompres gambar ke WebP dan mengembalikannya sebagai Data URI base64.
Future<String> compressImageToWebpDataUri(
  Uint8List rawBytes, {
  int maxWidth = 1080,
  int quality = 75,
}) async {
  final webpBytes = await compressImageToWebpBytes(
    rawBytes,
    maxWidth: maxWidth,
    quality: quality,
  );
  return 'data:image/webp;base64,${base64Encode(webpBytes)}';
}

/// Mendekode Data URI `data:image/...;base64,...` menjadi bytes jika valid.
Uint8List? tryDecodeImageDataUri(String uri) {
  if (!uri.startsWith('data:image/')) return null;
  final commaIndex = uri.indexOf(',');
  if (commaIndex < 0 || commaIndex + 1 >= uri.length) return null;
  try {
    return base64Decode(uri.substring(commaIndex + 1));
  } catch (_) {
    return null;
  }
}

/// Widget gambar postingan yang mendukung Data URI (base64 WebP) maupun URL HTTP(S)
/// secara aman di Flutter Web maupun Android APK.
class PostMediaImage extends StatelessWidget {
  const PostMediaImage({
    super.key,
    required this.uri,
    this.height,
    this.width = double.infinity,
    this.fit = BoxFit.cover,
  });

  final String uri;
  final double? height;
  final double? width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final cleanUri = uri.trim();
    if (cleanUri.isEmpty) return const SizedBox.shrink();

    final dataBytes = tryDecodeImageDataUri(cleanUri);
    if (dataBytes != null) {
      return Image.memory(
        dataBytes,
        height: height,
        width: width,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    }

    return Image.network(
      cleanUri,
      height: height,
      width: width,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          height: height ?? 160,
          width: width,
          color: const Color(0xFFF1F5F9),
          alignment: Alignment.center,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }
}
