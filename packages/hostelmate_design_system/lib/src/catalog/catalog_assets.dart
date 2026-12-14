import 'package:flutter/material.dart';
import '../components/hm_smart_image.dart';
import '../icons/app_icon_registry.dart';
import '../tokens/app_colors.dart';

/// Category of an illustration in [HmCatalogAssets].
enum HmCatalogCategory { clothing, meal, dish }

/// Typed catalog asset entry with stable key, display label, and package path.
class HmCatalogItem {
  const HmCatalogItem({
    required this.key,
    required this.label,
    required this.assetPath,
    required this.category,
  });

  final String key;
  final String label;
  final String assetPath;
  final HmCatalogCategory category;
}

/// Typed registry of original generated PNG illustrations for Laundry clothing
/// items and Mess meals & dishes.
abstract final class HmCatalogAssets {
  static const String packageName = 'hostelmate_design_system';
  static const String catalogScheme = 'catalog:';
  static const String catalogBase =
      'packages/hostelmate_design_system/assets/catalog';

  // -------------------------------------------------------------------------
  // Laundry Clothing Keys & Asset Paths
  // -------------------------------------------------------------------------
  static const String keyShirt = 'shirt';
  static const String keyTshirt = 'tshirt';
  static const String keyTrousers = 'trousers';
  static const String keyKurta = 'kurta';
  static const String keyBedsheet = 'bedsheet';
  static const String keyTowel = 'towel';
  static const String keyJacket = 'jacket';
  static const String keyDelicates = 'delicates';

  static const String shirt = '$catalogBase/clothing_shirt.png';
  static const String tshirt = '$catalogBase/clothing_tshirt.png';
  static const String trousers = '$catalogBase/clothing_trousers.png';
  static const String kurta = '$catalogBase/clothing_kurta.png';
  static const String bedsheet = '$catalogBase/clothing_bedsheet.png';
  static const String towel = '$catalogBase/clothing_towel.png';
  static const String jacket = '$catalogBase/clothing_jacket.png';
  static const String delicates = '$catalogBase/clothing_delicates.png';

  // -------------------------------------------------------------------------
  // Mess Meal Keys & Asset Paths
  // -------------------------------------------------------------------------
  static const String keyBreakfastPoha = 'breakfast_poha';
  static const String keyLunchThali = 'lunch_thali';
  static const String keyDinnerDalRoti = 'dinner_dal_roti';
  static const String keySnacksChai = 'snacks_chai';

  static const String breakfastPoha = '$catalogBase/meal_breakfast_poha.png';
  static const String lunchThali = '$catalogBase/meal_lunch_thali.png';
  static const String dinnerDalRoti = '$catalogBase/meal_dinner_dal_roti.png';
  static const String snacksChai = '$catalogBase/meal_snacks_chai.png';

  // -------------------------------------------------------------------------
  // Mess Individual Dish Keys & Asset Paths
  // -------------------------------------------------------------------------
  static const String keyDishDal = 'dish_dal';
  static const String keyDishRice = 'dish_rice';
  static const String keyDishRoti = 'dish_roti';
  static const String keyDishSabzi = 'dish_sabzi';
  static const String keyDishKheer = 'dish_kheer';

  static const String dishDal = '$catalogBase/dish_dal.png';
  static const String dishRice = '$catalogBase/dish_rice.png';
  static const String dishRoti = '$catalogBase/dish_roti.png';
  static const String dishSabzi = '$catalogBase/dish_sabzi.png';
  static const String dishKheer = '$catalogBase/dish_kheer.png';

  static const List<HmCatalogItem> clothingItems = <HmCatalogItem>[
    HmCatalogItem(
      key: keyShirt,
      label: 'Shirt',
      assetPath: shirt,
      category: HmCatalogCategory.clothing,
    ),
    HmCatalogItem(
      key: keyTshirt,
      label: 'T-Shirt',
      assetPath: tshirt,
      category: HmCatalogCategory.clothing,
    ),
    HmCatalogItem(
      key: keyTrousers,
      label: 'Trousers',
      assetPath: trousers,
      category: HmCatalogCategory.clothing,
    ),
    HmCatalogItem(
      key: keyKurta,
      label: 'Kurta',
      assetPath: kurta,
      category: HmCatalogCategory.clothing,
    ),
    HmCatalogItem(
      key: keyBedsheet,
      label: 'Bedsheet',
      assetPath: bedsheet,
      category: HmCatalogCategory.clothing,
    ),
    HmCatalogItem(
      key: keyTowel,
      label: 'Towel',
      assetPath: towel,
      category: HmCatalogCategory.clothing,
    ),
    HmCatalogItem(
      key: keyJacket,
      label: 'Jacket',
      assetPath: jacket,
      category: HmCatalogCategory.clothing,
    ),
    HmCatalogItem(
      key: keyDelicates,
      label: 'Delicates',
      assetPath: delicates,
      category: HmCatalogCategory.clothing,
    ),
  ];

  static const List<HmCatalogItem> mealPresets = <HmCatalogItem>[
    HmCatalogItem(
      key: keyBreakfastPoha,
      label: 'Breakfast Poha',
      assetPath: breakfastPoha,
      category: HmCatalogCategory.meal,
    ),
    HmCatalogItem(
      key: keyLunchThali,
      label: 'Lunch Thali',
      assetPath: lunchThali,
      category: HmCatalogCategory.meal,
    ),
    HmCatalogItem(
      key: keyDinnerDalRoti,
      label: 'Dinner Dal & Roti',
      assetPath: dinnerDalRoti,
      category: HmCatalogCategory.meal,
    ),
    HmCatalogItem(
      key: keySnacksChai,
      label: 'Snacks & Chai',
      assetPath: snacksChai,
      category: HmCatalogCategory.meal,
    ),
  ];

  static const List<HmCatalogItem> dishPresets = <HmCatalogItem>[
    HmCatalogItem(
      key: keyDishDal,
      label: 'Dal',
      assetPath: dishDal,
      category: HmCatalogCategory.dish,
    ),
    HmCatalogItem(
      key: keyDishRice,
      label: 'Rice',
      assetPath: dishRice,
      category: HmCatalogCategory.dish,
    ),
    HmCatalogItem(
      key: keyDishRoti,
      label: 'Roti',
      assetPath: dishRoti,
      category: HmCatalogCategory.dish,
    ),
    HmCatalogItem(
      key: keyDishSabzi,
      label: 'Sabzi',
      assetPath: dishSabzi,
      category: HmCatalogCategory.dish,
    ),
    HmCatalogItem(
      key: keyDishKheer,
      label: 'Kheer',
      assetPath: dishKheer,
      category: HmCatalogCategory.dish,
    ),
  ];

  static const List<HmCatalogItem> foodPresets = <HmCatalogItem>[
    ...mealPresets,
    ...dishPresets,
  ];

  static const List<HmCatalogItem> all = <HmCatalogItem>[
    ...clothingItems,
    ...mealPresets,
    ...dishPresets,
  ];

  /// Looks up an item by its exact typed key (e.g. `shirt`, `breakfast_poha`).
  static HmCatalogItem? findByKey(String key) {
    final normalized = key.trim().toLowerCase();
    for (final item in all) {
      if (item.key == normalized) return item;
    }
    return null;
  }

  /// Returns a human-readable label for [key], falling back to title case.
  static String labelForKey(String key) {
    final match = findByKey(key);
    if (match != null) return match.label;
    final cleaned = key.trim().replaceAll('_', ' ');
    if (cleaned.isEmpty) return 'Item';
    return cleaned
        .split(RegExp(r'\s+'))
        .map(
          (w) => w.isEmpty
              ? ''
              : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  /// Resolves a laundry clothing key (or label) to its catalog PNG asset path.
  static String clothingPathForKey(String keyOrLabel) {
    final norm = keyOrLabel.trim().toLowerCase();
    final direct = findByKey(norm);
    if (direct != null && direct.category == HmCatalogCategory.clothing) {
      return direct.assetPath;
    }
    if (norm.contains('t-shirt') ||
        norm.contains('tshirt') ||
        norm.contains('tee')) {
      return tshirt;
    }
    if (norm.contains('trouser') ||
        norm.contains('pant') ||
        norm.contains('jean')) {
      return trousers;
    }
    if (norm.contains('kurta') || norm.contains('ethnic')) {
      return kurta;
    }
    if (norm.contains('bedsheet') ||
        norm.contains('sheet') ||
        norm.contains('linen')) {
      return bedsheet;
    }
    if (norm.contains('towel')) return towel;
    if (norm.contains('jacket') ||
        norm.contains('hoodie') ||
        norm.contains('coat')) {
      return jacket;
    }
    if (norm.contains('delicate') ||
        norm.contains('silk') ||
        norm.contains('wool')) {
      return delicates;
    }
    return shirt;
  }

  /// Resolves a mess meal type (Breakfast, Lunch, Snacks, Dinner) to its preset photo.
  static String mealPhotoForType(String mealType) {
    final norm = mealType.trim().toLowerCase();
    if (norm.contains('breakfast') || norm.contains('poha')) {
      return breakfastPoha;
    }
    if (norm.contains('lunch') || norm.contains('thali')) {
      return lunchThali;
    }
    if (norm.contains('snack') ||
        norm.contains('chai') ||
        norm.contains('tea')) {
      return snacksChai;
    }
    return dinnerDalRoti;
  }

  /// Resolves an individual dish name (e.g. "Dal Makhani", "Jeera Rice", "Roti",
  /// "Mix Vegetable", "Kheer", "Poha") to the closest matching dish/meal asset.
  static String dishPhotoForName(String dishName) {
    final norm = dishName.trim().toLowerCase();
    final direct = findByKey(norm);
    if (direct != null && direct.category != HmCatalogCategory.clothing) {
      return direct.assetPath;
    }
    if (norm.contains('dal') ||
        norm.contains('rajma') ||
        norm.contains('chole')) {
      return dishDal;
    }
    if (norm.contains('rice') ||
        norm.contains('pulao') ||
        norm.contains('biryani')) {
      return dishRice;
    }
    if (norm.contains('roti') ||
        norm.contains('chapati') ||
        norm.contains('paratha') ||
        norm.contains('naan')) {
      return dishRoti;
    }
    if (norm.contains('sabzi') ||
        norm.contains('veg') ||
        norm.contains('paneer') ||
        norm.contains('aloo')) {
      return dishSabzi;
    }
    if (norm.contains('kheer') ||
        norm.contains('halwa') ||
        norm.contains('sweet') ||
        norm.contains('curd')) {
      return dishKheer;
    }
    if (norm.contains('poha') ||
        norm.contains('upma') ||
        norm.contains('idli')) {
      return breakfastPoha;
    }
    if (norm.contains('chai') ||
        norm.contains('tea') ||
        norm.contains('samosa') ||
        norm.contains('snack')) {
      return snacksChai;
    }
    if (norm.contains('thali')) {
      return lunchThali;
    }
    return dinnerDalRoti;
  }

  /// Encodes a catalog item key as a compact URI string (e.g. `catalog:shirt`).
  static String catalogUri(String key) {
    final normalized = key.trim().toLowerCase();
    if (normalized.startsWith(catalogScheme)) return normalized;
    return '$catalogScheme$normalized';
  }

  /// Resolves `catalog:<key>`, a raw key (`shirt`, `breakfast_poha`), or a
  /// bundled asset path into a Flutter asset path (`packages/hostelmate_design_system/assets/catalog/...`),
  /// returning null if [source] is a network URL, data URI, or unknown.
  static String? resolvePath(String? source) {
    final rel = resolvePackageRelativePath(source);
    if (rel != null) return 'packages/$packageName/$rel';
    if (source == null) return null;
    final trimmed = source.trim();
    if (trimmed.isEmpty) return null;
    if (isBundledAssetPath(trimmed)) return trimmed;
    return null;
  }

  /// Resolves `catalog:<key>`, a raw key (`shirt`, `breakfast_poha`), or a
  /// `packages/hostelmate_design_system/assets/catalog/...` path into a
  /// package-relative asset path (`assets/catalog/...`) suitable for
  /// `Image.asset(path, package: HmCatalogAssets.packageName)`.
  static String? resolvePackageRelativePath(String? source) {
    if (source == null) return null;
    final trimmed = source.trim();
    if (trimmed.isEmpty) return null;
    const prefix = 'packages/$packageName/';
    if (trimmed.startsWith('${prefix}assets/catalog/')) {
      return trimmed.substring(prefix.length);
    }
    if (trimmed.startsWith('assets/catalog/')) {
      return trimmed;
    }
    final key = trimmed.startsWith(catalogScheme)
        ? trimmed.substring(catalogScheme.length)
        : trimmed;
    final item = findByKey(key);
    if (item == null) return null;
    return item.assetPath.startsWith(prefix)
        ? item.assetPath.substring(prefix.length)
        : item.assetPath;
  }

  /// Returns true when [source] points to a bundled Flutter asset path.
  static bool isBundledAssetPath(String? source) {
    if (source == null) return false;
    final trimmed = source.trim();
    return trimmed.startsWith('packages/hostelmate_design_system/') ||
        trimmed.startsWith('assets/');
  }
}

/// Renders either a bundled [HmCatalogAssets] PNG (via `catalog:<key>`, raw
/// catalog key, or `packages/hostelmate_design_system/...` path) with
/// [Image.asset], or a data-URI / network image via [HmSmartImage], with
/// rounded clipping and safe fallback rendering.
class HmCatalogImage extends StatelessWidget {
  const HmCatalogImage({
    super.key,
    required this.source,
    this.fallbackAsset,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 10,
  });

  final String? source;
  final String? fallbackAsset;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final trimmed = source?.trim() ?? '';
    final resolved = HmCatalogAssets.resolvePath(trimmed);
    final effective = resolved ?? trimmed;
    final resolvedFallback =
        HmCatalogAssets.resolvePath(fallbackAsset) ??
        (fallbackAsset?.trim() ?? '');

    Widget content;
    if (effective.isEmpty) {
      content = _fallbackOrPlaceholder(resolvedFallback);
    } else if (HmCatalogAssets.isBundledAssetPath(effective)) {
      content = Image.asset(
        effective,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _fallbackOrPlaceholder(resolvedFallback),
      );
    } else {
      content = HmSmartImage(
        source: effective,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _fallbackOrPlaceholder(resolvedFallback),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: content,
    );
  }

  Widget _fallbackOrPlaceholder(String fb) {
    if (fb.isNotEmpty && HmCatalogAssets.isBundledAssetPath(fb)) {
      return Image.asset(
        fb,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: HmColors.surfaceMuted,
      alignment: Alignment.center,
      child: const HmSvgIcon(
        HmIcon.camera,
        size: 20,
        color: HmColors.textMuted,
      ),
    );
  }
}
