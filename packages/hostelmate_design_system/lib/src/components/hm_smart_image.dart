import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../catalog/catalog_assets.dart';

/// Renders an inline Spark-plan `data:image/...;base64,...` URI via
/// [Image.memory], a bundled `HmCatalogAssets` (`catalog:<key>`, raw key,
/// `assets/catalog/...`, or `packages/hostelmate_design_system/...`) via
/// [Image.asset], or a standard remote URL via [Image.network].
class HmSmartImage extends StatelessWidget {
  const HmSmartImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.errorBuilder,
  });

  final String source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final ImageErrorWidgetBuilder? errorBuilder;

  static Uint8List? tryDecodeDataUri(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('data:image/')) return null;
    final commaIdx = trimmed.indexOf(',');
    if (commaIdx < 0 || commaIdx + 1 >= trimmed.length) return null;
    try {
      return base64Decode(trimmed.substring(commaIdx + 1));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = source.trim();
    final bytes = tryDecodeDataUri(trimmed);
    if (bytes != null) {
      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: errorBuilder,
      );
    }

    final catalogAsset = HmCatalogAssets.resolvePackageRelativePath(trimmed);
    if (catalogAsset != null) {
      return Image.asset(
        catalogAsset,
        package: HmCatalogAssets.packageName,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: errorBuilder,
      );
    }

    if (trimmed.startsWith('packages/hostelmate_design_system/')) {
      return Image.asset(
        trimmed.substring('packages/hostelmate_design_system/'.length),
        package: HmCatalogAssets.packageName,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: errorBuilder,
      );
    }

    if (trimmed.startsWith('assets/')) {
      return Image.asset(
        trimmed,
        package: HmCatalogAssets.packageName,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: errorBuilder,
      );
    }

    return Image.network(
      trimmed,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: errorBuilder,
    );
  }
}
