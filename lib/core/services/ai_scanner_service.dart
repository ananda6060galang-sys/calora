import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/ai_quota.dart';
import '../../models/food.dart';
import '../config/supabase_config.dart';

/// Error category distinguishing quota limits from temporary/auth failures.
enum AiScanErrorType {
  none,
  quotaExceeded,
  authExpired,
  network,
  payloadTooLarge,
  server,
}

/// Result envelope returned by the AI food scanner
class AiScanResult {
  final bool success;
  final Food? food;
  final double confidence;
  final List<String> ingredients;
  final String? model;
  final String? errorMessage;
  final AiScanErrorType errorType;
  final FeatureQuota? quota;

  const AiScanResult({
    required this.success,
    this.food,
    this.confidence = 0.0,
    this.ingredients = const [],
    this.model,
    this.errorMessage,
    this.errorType = AiScanErrorType.none,
    this.quota,
  });
}

/// Service handling image capturing and AI food recognition via Supabase Edge Function
class AiScannerService {
  final ImagePicker _picker;
  final http.Client _httpClient;
  final SupabaseClient? _explicitSupabaseClient;

  AiScannerService({
    ImagePicker? picker,
    http.Client? httpClient,
    SupabaseClient? supabaseClient,
  })  : _picker = picker ?? ImagePicker(),
        _httpClient = httpClient ?? http.Client(),
        _explicitSupabaseClient = supabaseClient;

  SupabaseClient? get _client {
    if (_explicitSupabaseClient != null) return _explicitSupabaseClient;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static final Uri _scanEndpoint = Uri.parse(
    '${SupabaseConfig.url}/functions/v1/scan-food',
  );

  /// Pick an image from Camera or Gallery with automatic compression to max 1024x1024
  Future<XFile?> pickFoodImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 82, // Balanced JPEG compression
      );
      return file;
    } catch (_) {
      return null;
    }
  }

  /// Analyze the food or nutrition label image by sending base64 to Edge Function
  Future<AiScanResult> scanFoodImage(
    XFile imageFile, {
    String scanMode = 'food_photo',
    String? barcode,
    String? productHint,
  }) async {
    try {
      final Uint8List bytes = await imageFile.readAsBytes();
      final String base64Image = base64Encode(bytes);

      final mimeType = imageFile.name.toLowerCase().endsWith('.png')
          ? 'image/png'
          : 'image/jpeg';

      final session = _client?.auth.currentSession;
      final accessToken = session?.accessToken;

      final headers = <String, String>{
        'Content-Type': 'application/json',
        'apikey': SupabaseConfig.publishableKey,
      };

      if (accessToken != null && accessToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $accessToken';
      }

      final payload = <String, dynamic>{
        'imageBase64': base64Image,
        'mimeType': mimeType,
        'scanMode': scanMode,
        if (barcode != null && barcode.trim().isNotEmpty)
          'barcode': barcode.trim(),
        if (productHint != null && productHint.trim().isNotEmpty)
          'productHint': productHint.trim(),
      };

      final response = await _httpClient
          .post(
            _scanEndpoint,
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 25));

      Map<String, dynamic>? decoded;
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {}

      final FeatureQuota? parsedQuota = decoded?['quota'] is Map
          ? FeatureQuota.fromJson(
              Map<String, dynamic>.from(decoded!['quota'] as Map),
              fallbackFeature: AiFeature.scanFood,
            )
          : null;

      if (response.statusCode == 200 && decoded != null) {
        final model = decoded['model']?.toString() ?? 'gemini-3.1-flash-lite';
        debugPrint('[AI Food Scanner] Successfully recognized food via model: $model');

        if (decoded['success'] == true && decoded['food'] != null) {
          final foodJson = Map<String, dynamic>.from(decoded['food'] as Map);
          final food = Food.fromJson(foodJson);
          final confidence = (decoded['confidence'] as num?)?.toDouble() ?? 0.85;
          final rawIngredients = decoded['ingredients'] as List<dynamic>? ?? [];
          final ingredients = rawIngredients.map((e) => e.toString()).toList();

          return AiScanResult(
            success: true,
            food: food,
            confidence: confidence,
            ingredients: ingredients,
            model: model,
            quota: parsedQuota,
          );
        } else {
          return AiScanResult(
            success: false,
            errorType: AiScanErrorType.server,
            errorMessage: decoded['error']?.toString() ?? 'Could not recognize food',
            quota: parsedQuota,
          );
        }
      } else if (response.statusCode == 429 ||
          decoded?['code'] == 'QUOTA_EXCEEDED') {
        return AiScanResult(
          success: false,
          errorType: AiScanErrorType.quotaExceeded,
          errorMessage:
              decoded?['error']?.toString() ?? 'Free AI scan quota reached.',
          quota: parsedQuota ??
              FeatureQuota.initial(AiFeature.scanFood).copyWith(
                used: AiFeature.scanFood.freeLimit,
                remaining: 0,
                isLoaded: true,
              ),
        );
      } else if (response.statusCode == 401) {
        return const AiScanResult(
          success: false,
          errorType: AiScanErrorType.authExpired,
          errorMessage: 'Authentication required. Please log in.',
        );
      } else if (response.statusCode == 413) {
        return const AiScanResult(
          success: false,
          errorType: AiScanErrorType.payloadTooLarge,
          errorMessage: 'Image is too large. Please select a smaller photo.',
        );
      } else {
        return AiScanResult(
          success: false,
          errorType: AiScanErrorType.server,
          errorMessage: 'Server error: ${response.statusCode}',
          quota: parsedQuota,
        );
      }
    } on TimeoutException {
      return const AiScanResult(
        success: false,
        errorType: AiScanErrorType.network,
        errorMessage: 'Connection timed out. Check your internet and try again.',
      );
    } catch (e) {
      return AiScanResult(
        success: false,
        errorType: AiScanErrorType.network,
        errorMessage: e.toString(),
      );
    }
  }
}
