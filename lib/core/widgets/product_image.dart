import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../theme/app_colors.dart';
import 'async_state_view.dart';

/// Menampilkan gambar produk dari path web (`/products/...`), asset Flutter,
/// URL jaringan, atau file lokal hasil unggahan galeri.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.borderRadius = 8,
    this.fit = BoxFit.cover,
    this.cacheWidth,
  });

  final String source;
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;
  final int? cacheWidth;

  static final Map<String, Uint8List> _memoryImageCache = {};

  static Uint8List? _decodeDataUri(String source) {
    final cached = _memoryImageCache[source];
    if (cached != null) return cached;
    try {
      final bytes = UriData.parse(source).contentAsBytes();
      if (_memoryImageCache.length >= 30) {
        _memoryImageCache.remove(_memoryImageCache.keys.first);
      }
      _memoryImageCache[source] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  static String? resolveAssetPath(String raw) {
    if (raw.startsWith('/products/')) {
      return 'assets$raw';
    }
    if (raw.startsWith('assets/')) {
      return raw;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final assetPath = resolveAssetPath(source);
    Widget child;

    if (source.isEmpty) {
      child = _placeholder();
    } else if (assetPath != null) {
      child = Image.asset(
        assetPath,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else if (source.startsWith('data:image/')) {
      final bytes = _decodeDataUri(source);
      if (bytes != null) {
        child = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          cacheWidth: cacheWidth,
          errorBuilder: (_, __, ___) => _placeholder(),
        );
      } else {
        child = _placeholder();
      }
    } else if (source.startsWith('http://') || source.startsWith('https://')) {
      child = Image.network(
        source,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        loadingBuilder: (_, widget, progress) =>
            progress == null ? widget : _shimmerPlaceholder(),
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else if (!kIsWeb) {
      child = Image.file(
        File(source),
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else {
      child = Image.network(
        source,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        loadingBuilder: (_, widget, progress) =>
            progress == null ? widget : _shimmerPlaceholder(),
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        color: AppColors.surfaceSubtle,
        child: child,
      ),
    );
  }

  Widget _shimmerPlaceholder() {
    return ShimmerSweep(
      child: ShimmerBox(
        width: width,
        height: height ?? 64,
        borderRadius: 0,
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.background,
      alignment: Alignment.center,
      child: Icon(
        PhosphorIconsRegular.devices,
        color: AppColors.textMuted,
        size: 24,
      ),
    );
  }
}
