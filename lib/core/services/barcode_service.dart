import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/food.dart';
import '../../models/indonesian_foods_data.dart';
import '../../models/mock_data.dart';
import '../config/supabase_config.dart';

/// Status of the barcode lookup operation.
enum BarcodeLookupStatus {
  found,
  incompleteNutrition,
  notFound,
  invalid,
  error,
}

/// Result of looking up a barcode across Calora, Open Food Facts, and USDA.
class BarcodeLookupResult {
  const BarcodeLookupResult({
    required this.status,
    required this.barcode,
    this.food,
    this.source,
    this.errorMessage,
    this.partialFoodName,
    this.partialBrand,
    this.partialImageUrl,
  });

  final BarcodeLookupStatus status;
  final String barcode;
  final Food? food;
  final String? source;
  final String? errorMessage;
  final String? partialFoodName;
  final String? partialBrand;
  final String? partialImageUrl;

  bool get isFound => status == BarcodeLookupStatus.found && food != null;
  bool get isIncompleteNutrition =>
      status == BarcodeLookupStatus.incompleteNutrition;
  bool get isNotFound => status == BarcodeLookupStatus.notFound;
  bool get isInvalid => status == BarcodeLookupStatus.invalid;
  bool get isError => status == BarcodeLookupStatus.error;

  factory BarcodeLookupResult.found(
    Food food, {
    required String barcode,
    String? source,
  }) {
    return BarcodeLookupResult(
      status: BarcodeLookupStatus.found,
      barcode: barcode,
      food: food,
      source: source ?? food.source,
    );
  }

  factory BarcodeLookupResult.incompleteNutrition({
    required String barcode,
    required String foodName,
    String? brand,
    String? imageUrl,
    String? source,
  }) {
    return BarcodeLookupResult(
      status: BarcodeLookupStatus.incompleteNutrition,
      barcode: barcode,
      source: source,
      partialFoodName: foodName,
      partialBrand: brand,
      partialImageUrl: imageUrl,
      errorMessage:
          'Produk ditemukan, tetapi data nutrisi belum tersedia di database.',
    );
  }

  factory BarcodeLookupResult.notFound({required String barcode}) {
    return BarcodeLookupResult(
      status: BarcodeLookupStatus.notFound,
      barcode: barcode,
    );
  }

  factory BarcodeLookupResult.invalid({required String barcode, String? reason}) {
    return BarcodeLookupResult(
      status: BarcodeLookupStatus.invalid,
      barcode: barcode,
      errorMessage: reason ?? 'Invalid barcode number',
    );
  }

  factory BarcodeLookupResult.error({required String barcode, required String message}) {
    return BarcodeLookupResult(
      status: BarcodeLookupStatus.error,
      barcode: barcode,
      errorMessage: message,
    );
  }
}

/// Normalizes and cleans raw barcode input while preserving leading zeros.
class BarcodeUtils {
  BarcodeUtils._();

  /// Normalizes a raw barcode:
  /// - Trims leading and trailing whitespace
  /// - Strips spaces and hyphens commonly found on human-readable labels
  /// - Preserves leading zeros (e.g., UPC-A '089686010955')
  /// - Validates reasonable length (4 to 18 digits for standard barcodes, e.g. UPC-E 6-8, EAN-8 8, UPC-A 12, EAN-13 13, ITF-14 14)
  /// - Supports alphanumeric barcodes (e.g. Code 128, Code 39)
  static String? normalize(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // Alphanumeric barcode (e.g. Code 128 / Code 39 food inventory codes)
    if (RegExp(r'[a-zA-Z]').hasMatch(trimmed)) {
      if (trimmed.length >= 4 && trimmed.length <= 32) {
        return trimmed;
      }
      return null;
    }

    // Pure numeric barcode (UPC-E, EAN-8, UPC-A, EAN-13, ITF-14, etc.)
    final digitsOnly = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length >= 4 && digitsOnly.length <= 18) {
      return digitsOnly;
    }
    return null;
  }
}

/// Service that executes product lookup in the exact priority order:
/// 1. Calora Foods database
/// 2. Open Food Facts
/// 3. USDA FoodData Central (via Edge Function)
/// 4. Food Request fallback (signaled via notFound status)
class BarcodeService {
  BarcodeService({
    SupabaseClient? supabaseClient,
    http.Client? httpClient,
  })  : _explicitSupabase = supabaseClient,
        _http = httpClient ?? http.Client();

  final SupabaseClient? _explicitSupabase;
  final http.Client _http;

  SupabaseClient? get _supabase {
    if (_explicitSupabase != null) return _explicitSupabase;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Uri get _edgeFunctionUri =>
      Uri.parse('${SupabaseConfig.url}/functions/v1/fatsecret-food');

  Map<String, String> _buildEdgeFunctionHeaders() {
    final session = _supabase?.auth.currentSession;
    final accessToken = session?.accessToken;
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'apikey': SupabaseConfig.publishableKey,
    };
    if (accessToken != null && accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }
    return headers;
  }

  static List<String> _barcodeVariants(String barcode) {
    final variants = <String>[barcode];
    if (barcode.length == 12) {
      variants.add('0$barcode');
    } else if (barcode.length == 13 && barcode.startsWith('0')) {
      variants.add(barcode.substring(1));
    }
    return variants;
  }

  /// Looks up a product by raw or normalized barcode.
  Future<BarcodeLookupResult> lookup(String rawBarcode) async {
    final normalized = BarcodeUtils.normalize(rawBarcode);
    if (normalized == null) {
      return BarcodeLookupResult.invalid(
        barcode: rawBarcode.trim(),
        reason: 'Invalid barcode format',
      );
    }

    try {
      Food? partialProductHint;

      // ── PRIORITY 1: Calora Foods database ──
      final caloraFood = await _queryCaloraDatabase(normalized);
      if (caloraFood != null) {
        if (_hasUsableNutrition(caloraFood)) {
          return BarcodeLookupResult.found(
            caloraFood,
            barcode: normalized,
            source: 'calora',
          );
        }
        partialProductHint ??= caloraFood;
      }

      // ── PRIORITY 2 & 3: Open Food Facts v3 + USDA Edge Function in parallel ──
      Food? offPartial;
      Food? usdaPartial;

      final results = await Future.wait<Food?>([
        _queryOpenFoodFacts(
          normalized,
          onPartialMatch: (partial) => offPartial ??= partial,
        ),
        _queryUsda(
          normalized,
          onPartialMatch: (partial) => usdaPartial ??= partial,
        ),
      ]);

      final offFood = results[0];
      if (offFood != null) {
        return BarcodeLookupResult.found(
          offFood,
          barcode: normalized,
          source: 'openfoodfacts',
        );
      }

      final usdaFood = results[1];
      if (usdaFood != null) {
        return BarcodeLookupResult.found(
          usdaFood,
          barcode: normalized,
          source: usdaFood.source,
        );
      }

      partialProductHint ??= offPartial ?? usdaPartial;

      // If a product shell existed (e.g. Open Food Facts name with empty
      // nutriments) and no source had nutrition data, surface an explicit
      // incomplete-nutrition result rather than showing fake 0s.
      if (partialProductHint != null) {
        return BarcodeLookupResult.incompleteNutrition(
          barcode: normalized,
          foodName: partialProductHint.name,
          brand: partialProductHint.brand,
          imageUrl: partialProductHint.imageUrl,
          source: partialProductHint.source,
        );
      }

      // ── PRIORITY 4: Not Found ──
      return BarcodeLookupResult.notFound(barcode: normalized);
    } catch (e) {
      debugPrint('Barcode lookup error: $e');
      return BarcodeLookupResult.error(
        barcode: normalized,
        message: 'We could not load this product. Try again.',
      );
    }
  }

  /// Queries Supabase public.foods by barcode, with local catalog fallback.
  Future<Food?> _queryCaloraDatabase(String barcode) async {
    final variants = _barcodeVariants(barcode);
    final client = _supabase;
    if (client != null) {
      try {
        final query = client
            .from('foods')
            .select('*, food_categories(name)');
        final response = await (variants.length == 1
                ? query.eq('barcode', variants.first)
                : query.inFilter('barcode', variants))
            .limit(1)
            .maybeSingle()
            .timeout(const Duration(seconds: 4));

        if (response != null) {
          return Food.fromSupabase(response);
        }
      } catch (e) {
        debugPrint('Calora DB barcode query note: $e');
      }
    }

    // Check in-memory local Indonesian & demo catalog
    try {
      final allLocal = [...indonesianFoods, ...demoFoods];
      final matched = allLocal.firstWhere(
        (f) => f.barcode != null && variants.contains(f.barcode),
        orElse: () => const Food(
          id: '',
          name: '',
          servingLabel: '',
          calories: 0,
          proteinG: 0,
          carbsG: 0,
          fatG: 0,
        ),
      );
      if (matched.id.isNotEmpty) {
        return matched.copyWith(source: 'calora');
      }
    } catch (_) {}

    return null;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      final cleaned = value.trim().replaceAll(',', '.');
      if (cleaned.isEmpty) return null;
      return double.tryParse(cleaned);
    }
    return null;
  }

  static double? _pickNutrient(
    Map<String, dynamic> nutriments,
    List<String> keys,
  ) {
    for (final key in keys) {
      final parsed = _parseDouble(nutriments[key]);
      if (parsed != null) return parsed;
    }
    return null;
  }

  /// Plain water, unsweetened coffee/tea, and zero-calorie diet drinks can
  /// legitimately have 0 kcal and 0g macros. All other foods returning all-zero
  /// nutrition represent incomplete database records and must not pass as valid.
  static bool _hasUsableNutrition(Food food) {
    if (food.calories > 0 ||
        food.proteinG > 0 ||
        food.carbsG > 0 ||
        food.fatG > 0) {
      return true;
    }
    final text = '${food.name} ${food.category}'.toLowerCase();
    return RegExp(
      r'\b(air mineral|mineral water|sparkling water|drinking water|spring water|pure water|aqua|le minerale|club soda|seltzer|black coffee|zero sugar|calorie zero|0 kcal)\b',
    ).hasMatch(text);
  }

  static double _round1(double value) => (value * 10).roundToDouble() / 10.0;

  static double _estimateAtwaterCalories(double p, double c, double f) =>
      (p * 4.0) + (c * 4.0) + (f * 9.0);

  /// Queries Open Food Facts public JSON API (v3 with v2 payload compatibility).
  Future<Food?> _queryOpenFoodFacts(
    String barcode, {
    void Function(Food partial)? onPartialMatch,
  }) async {
    final candidateBarcodes = _barcodeVariants(barcode);

    for (final code in candidateBarcodes) {
      try {
        final uri = Uri.parse(
          'https://world.openfoodfacts.org/api/v3/product/$code.json?fields=code,product_name,product_name_en,product_name_id,generic_name,brands,brand_owner,nutriments,serving_size,serving_quantity,image_front_url,image_url,image_small_url,categories',
        );
        final res = await _http.get(
          uri,
          headers: {
            'User-Agent':
                'Calora - Flutter Nutrition App - Version 1.0 (calora.nutrition@gmail.com)',
          },
        ).timeout(const Duration(seconds: 5));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final status = data['status'];
          final product = data['product'];
          final isFoundStatus = status == 1 ||
              status == 'success' ||
              status == 'success_with_warnings';

          if (isFoundStatus && product is Map<String, dynamic>) {
            final parsedFood = _parseOpenFoodFactsProduct(code, product);
            if (parsedFood != null) {
              if (_hasUsableNutrition(parsedFood)) {
                return parsedFood;
              }
              onPartialMatch?.call(parsedFood);
            }
          }
        }
      } catch (e) {
        debugPrint('Open Food Facts lookup error for $code: $e');
      }
    }

    return null;
  }

  /// Parses an Open Food Facts product payload into Calora's Food model.
  Food? _parseOpenFoodFactsProduct(
    String barcode,
    Map<String, dynamic> product,
  ) {
    // 1. Product Name & Brand
    final rawName = (product['product_name'] ??
            product['product_name_id'] ??
            product['product_name_en'] ??
            product['generic_name'] ??
            '')
        .toString()
        .trim();

    final rawBrand = (product['brands'] ?? product['brand_owner'] ?? '')
        .toString()
        .trim();

    if (rawName.isEmpty && rawBrand.isEmpty) return null;

    final displayName = rawName.isNotEmpty
        ? (rawBrand.isNotEmpty &&
                !rawName.toLowerCase().contains(rawBrand.toLowerCase())
            ? '$rawBrand $rawName'
            : rawName)
        : rawBrand;

    // 2. Serving & Portion Size
    final rawServingSize = (product['serving_size'] ?? '').toString().trim();
    final servingQuantity = _parseDouble(product['serving_quantity']);
    final isLiquid = rawServingSize.toLowerCase().contains('ml');
    final metricUnit = isLiquid ? 'ml' : 'g';

    double portionGrams = 100.0;
    if (servingQuantity != null && servingQuantity > 0) {
      portionGrams = servingQuantity;
    } else if (rawServingSize.isNotEmpty) {
      final gramMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(?:g|ml)\b', caseSensitive: false)
          .firstMatch(rawServingSize);
      if (gramMatch != null) {
        final parsed = double.tryParse(gramMatch.group(1)!);
        if (parsed != null && parsed > 0) {
          portionGrams = parsed;
        }
      }
    }

    // 3. Nutriments (accepts both numeric and numeric-string payloads safely)
    final rawNutriments = product['nutriments'];
    final nutriments = rawNutriments is Map<String, dynamic>
        ? rawNutriments
        : (rawNutriments is Map
            ? Map<String, dynamic>.from(rawNutriments)
            : <String, dynamic>{});

    // Extract per-100g/ml metrics
    double? kcal100 = _pickNutrient(nutriments, const [
      'energy-kcal_100g',
      'energy-kcal_value',
      'energy-kcal',
      'energy-kcal_prepared_100g',
    ]);
    if (kcal100 == null) {
      final kj100 = _pickNutrient(nutriments, const [
        'energy-kj_100g',
        'energy-kj_value',
        'energy_100g',
        'energy',
      ]);
      if (kj100 != null) {
        final unit = (nutriments['energy_unit'] ?? 'kJ').toString().toLowerCase();
        kcal100 = unit == 'kcal' ? kj100 : (kj100 / 4.184);
      }
    }

    final protein100 = _pickNutrient(nutriments, const [
      'proteins_100g',
      'proteins_value',
      'proteins',
      'proteins_prepared_100g',
    ]);
    final carbs100 = _pickNutrient(nutriments, const [
      'carbohydrates_100g',
      'carbohydrates_value',
      'carbohydrates',
      'carbohydrates_prepared_100g',
    ]);
    final fat100 = _pickNutrient(nutriments, const [
      'fat_100g',
      'fat_value',
      'fat',
      'fat_prepared_100g',
    ]);

    if ((kcal100 == null || kcal100 == 0) &&
        ((protein100 ?? 0) > 0 || (carbs100 ?? 0) > 0 || (fat100 ?? 0) > 0)) {
      kcal100 = _estimateAtwaterCalories(
        protein100 ?? 0.0,
        carbs100 ?? 0.0,
        fat100 ?? 0.0,
      );
    }

    // Extract explicit per-serving metrics
    double? kcalServing = _pickNutrient(nutriments, const [
      'energy-kcal_serving',
      'energy-kcal_prepared_serving',
    ]);
    if (kcalServing == null) {
      final kjServing = _pickNutrient(nutriments, const [
        'energy-kj_serving',
        'energy_serving',
      ]);
      if (kjServing != null) {
        final unit = (nutriments['energy_unit'] ?? 'kJ').toString().toLowerCase();
        kcalServing = unit == 'kcal' ? kjServing : (kjServing / 4.184);
      }
    }
    final proteinServing = _pickNutrient(nutriments, const [
      'proteins_serving',
      'proteins_prepared_serving',
    ]);
    final carbsServing = _pickNutrient(nutriments, const [
      'carbohydrates_serving',
      'carbohydrates_prepared_serving',
    ]);
    final fatServing = _pickNutrient(nutriments, const [
      'fat_serving',
      'fat_prepared_serving',
    ]);

    if ((kcalServing == null || kcalServing == 0) &&
        ((proteinServing ?? 0) > 0 ||
            (carbsServing ?? 0) > 0 ||
            (fatServing ?? 0) > 0)) {
      kcalServing = _estimateAtwaterCalories(
        proteinServing ?? 0.0,
        carbsServing ?? 0.0,
        fatServing ?? 0.0,
      );
    }

    // Resolve true values for portionGrams (scaling per-100g when serving keys are omitted)
    final ratio = portionGrams / 100.0;
    final resolvedProtein = _round1(
      proteinServing ?? ((protein100 ?? 0.0) * ratio),
    );
    final resolvedCarbs = _round1(
      carbsServing ?? ((carbs100 ?? 0.0) * ratio),
    );
    final resolvedFat = _round1(
      fatServing ?? ((fat100 ?? 0.0) * ratio),
    );

    double resolvedCaloriesDouble =
        kcalServing ?? ((kcal100 ?? 0.0) * ratio);
    if (resolvedCaloriesDouble == 0 &&
        (resolvedProtein > 0 || resolvedCarbs > 0 || resolvedFat > 0)) {
      resolvedCaloriesDouble = _estimateAtwaterCalories(
        resolvedProtein,
        resolvedCarbs,
        resolvedFat,
      );
    }
    final calories = resolvedCaloriesDouble.round();

    final servingLabel = rawServingSize.isNotEmpty
        ? rawServingSize
        : '${portionGrams.round()} $metricUnit';

    // 4. Product Image
    final imageUrl = (product['image_front_url'] ??
            product['image_url'] ??
            product['image_small_url'])
        ?.toString();

    // 5. Category
    final categories = (product['categories'] ?? '').toString();
    String category = 'Packaged Food';
    if (categories.toLowerCase().contains('beverage') ||
        categories.toLowerCase().contains('drink')) {
      category = 'Beverages';
    } else if (categories.toLowerCase().contains('dairy') ||
        categories.toLowerCase().contains('milk') ||
        categories.toLowerCase().contains('yogurt')) {
      category = 'Dairy';
    } else if (categories.toLowerCase().contains('snack')) {
      category = 'Snack';
    }

    final foodId = 'off_$barcode';

    final servingsList = <FoodServing>[
      FoodServing(
        servingId: '${foodId}_serving',
        servingDescription: servingLabel,
        calories: calories,
        proteinG: resolvedProtein,
        carbsG: resolvedCarbs,
        fatG: resolvedFat,
        metricServingAmount: portionGrams,
        metricServingUnit: metricUnit,
        numberOfUnits: 1.0,
      ),
    ];

    // Add secondary 100g/100ml reference option when serving size differs from 100
    final hasPer100Data = (kcal100 ?? 0) > 0 ||
        (protein100 ?? 0) > 0 ||
        (carbs100 ?? 0) > 0 ||
        (fat100 ?? 0) > 0;
    if ((portionGrams - 100.0).abs() > 0.1 && hasPer100Data) {
      servingsList.add(
        FoodServing(
          servingId: '${foodId}_100g',
          servingDescription: '100 $metricUnit',
          calories: (kcal100 ?? 0.0).round(),
          proteinG: _round1(protein100 ?? 0.0),
          carbsG: _round1(carbs100 ?? 0.0),
          fatG: _round1(fat100 ?? 0.0),
          metricServingAmount: 100.0,
          metricServingUnit: metricUnit,
          numberOfUnits: 1.0,
        ),
      );
    }

    return Food(
      id: foodId,
      name: displayName,
      servingLabel: servingLabel,
      calories: calories,
      proteinG: resolvedProtein,
      carbsG: resolvedCarbs,
      fatG: resolvedFat,
      portionGrams: portionGrams,
      category: category,
      source: 'openfoodfacts',
      barcode: barcode,
      brand: rawBrand.isNotEmpty ? rawBrand : null,
      imageUrl: imageUrl,
      servings: servingsList,
    );
  }

  /// Queries USDA FoodData Central / FatSecret via Supabase Edge Function fatsecret-food.
  Future<Food?> _queryUsda(
    String barcode, {
    void Function(Food partial)? onPartialMatch,
  }) async {
    try {
      final response = await _http
          .post(
            _edgeFunctionUri,
            headers: _buildEdgeFunctionHeaders(),
            body: jsonEncode({
              'action': 'barcode',
              'barcode': barcode,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final rawFood = data['food'] as Map<String, dynamic>?;
        if (rawFood != null) {
          final parsed = Food.fromJson(rawFood);
          final resolvedSource =
              data['source']?.toString().trim().isNotEmpty == true
                  ? data['source'].toString().trim()
                  : parsed.source;
          final food = parsed.copyWith(
            source: resolvedSource,
            barcode: barcode,
          );
          if (_hasUsableNutrition(food)) {
            return food;
          }
          onPartialMatch?.call(food);
        }
      }
    } catch (e) {
      debugPrint('USDA Edge Function barcode query note: $e');
    }

    return null;
  }
}

/// Riverpod provider for BarcodeService.
final barcodeServiceProvider = Provider<BarcodeService>((ref) {
  return BarcodeService();
});

