import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/network/network_info.dart';
import '../../../models/clothing_image_analysis.dart';
import '../../../models/clothing_item.dart';

class ClothingImageAnalysisService {
  const ClothingImageAnalysisService(this._dio, this._networkInfo);

  final Dio _dio;
  final NetworkInfo _networkInfo;

  Future<ClothingImageAnalysis> analyze({
    required String imagePath,
    required String apiKey,
  }) async {
    final fallback = _fallbackFromImagePath(imagePath);

    if (apiKey.trim().isEmpty) {
      return fallback.copyWith(
        usedAi: false,
        source: 'free-default',
      );
    }

    if (!await _networkInfo.isConnected) {
      return fallback.copyWith(
        usedAi: false,
        source: 'offline-default',
      );
    }

    try {
      final file = File(imagePath);
      if (!file.existsSync()) {
        return fallback.copyWith(source: 'file-missing');
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return fallback.copyWith(source: 'empty-file');
      }

      final endpoint =
          '${AppConstants.geminiBaseUrl}/${AppConstants.geminiModel}:generateContent';

      final requestBody = {
        'contents': [
          {
            'role': 'user',
            'parts': [
              {
                'text': _analysisPrompt,
              },
              {
                'inline_data': {
                  'mime_type': _mimeType(imagePath),
                  'data': base64Encode(bytes),
                },
              },
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.2,
          'responseMimeType': 'application/json',
        },
      };

      final response = await _dio.post(
        endpoint,
        queryParameters: {'key': apiKey.trim()},
        data: requestBody,
      );

      if ((response.statusCode ?? 500) >= 400) {
        return fallback.copyWith(source: 'api-http-fallback');
      }

      final payload = response.data as Map<String, dynamic>;
      final textResponse = _extractTextResponse(payload);
      final decoded = jsonDecode(_normalizeJson(textResponse));

      if (decoded is! Map<String, dynamic>) {
        return fallback.copyWith(source: 'json-format-fallback');
      }

      return _parseAiAnalysis(decoded, fallback);
    } catch (_) {
      return fallback.copyWith(source: 'exception-fallback');
    }
  }

  ClothingImageAnalysis _parseAiAnalysis(
    Map<String, dynamic> raw,
    ClothingImageAnalysis fallback,
  ) {
    final categoryRaw = (raw['category'] ?? '').toString();
    final normalizedCategory = _normalizeCategory(categoryRaw);
    final category = clothingCategoryFromString(normalizedCategory);
    final colorNames = _normalizeColorList(raw['colors'], fallback.colorNames);
    final pattern = _normalizePattern(
      _safeText(raw['pattern']) ?? fallback.pattern,
    );

    return ClothingImageAnalysis(
      name: _normalizeName(
        raw['name'],
        category,
        colorNames,
        fallback.name,
        pattern: pattern,
      ),
      category: category,
      colorNames: colorNames,
      pattern: pattern,
      fabric: _normalizeFabric(_safeText(raw['fabric']) ?? fallback.fabric),
      seasons: _normalizeSeasons(_safeStringList(raw['seasons'], fallback.seasons)),
      occasions: _normalizeOccasions(
        _safeStringList(raw['occasions'], fallback.occasions),
      ),
      styleTags: _normalizeStyleTags(
        _safeStringList(raw['styleTags'], fallback.styleTags),
      ),
      usedAi: true,
      source: 'gemini-analysis',
    );
  }

  ClothingImageAnalysis _fallbackFromImagePath(String imagePath) {
    final fileName = imagePath.split(RegExp(r'[\\/]')).last;
    final stem = fileName.split('.').first;

    final normalized = stem
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final lower = normalized.toLowerCase();

    final guessedCategory = _guessCategoryFromText(lower);

    final detectedColors = <String>[];
    const knownColors = [
      'black',
      'white',
      'beige',
      'brown',
      'blue',
      'navy',
      'green',
      'olive',
      'red',
      'burgundy',
      'gray',
      'grey',
      'pink',
      'purple',
      'yellow',
      'orange',
    ];

    for (final color in knownColors) {
      if (lower.contains(color)) {
        detectedColors.add(color == 'grey' ? 'gray' : color);
      }
    }

    final pattern = _guessPattern(lower);
    final fabric = _guessFabric(lower);
    final guessedName = (normalized.isEmpty || _looksLikeCameraFileName(normalized))
        ? _buildNameFromCategory(
            guessedCategory,
            detectedColors.isEmpty ? const ['neutral'] : detectedColors,
            pattern,
          )
        : _capitalizeWords(normalized);

    return ClothingImageAnalysis(
      name: guessedName,
      category: guessedCategory,
      colorNames: detectedColors.isEmpty ? const ['neutral'] : detectedColors,
      pattern: pattern,
      fabric: fabric,
      seasons: const ['all'],
      occasions: const ['daily'],
      styleTags: const ['casual'],
      usedAi: false,
      source: 'filename-default',
    );
  }

  ClothingCategory _guessCategoryFromText(String value) {
    if (_containsAny(value, ['dress', 'gown'])) {
      return ClothingCategory.dress;
    }
    if (_containsAny(value, [
      'shoe',
      'sneaker',
      'boot',
      'loafer',
      'heel',
      'sandals',
      'sandal',
      'trainer',
      'slipper',
      'flat',
      'pump',
    ])) {
      return ClothingCategory.shoes;
    }
    if (_containsAny(value, [
      'coat',
      'jacket',
      'hoodie',
      'blazer',
      'cardigan',
      'parka',
      'trench',
      'windbreaker',
      'bomber',
    ])) {
      return ClothingCategory.outer;
    }
    if (_containsAny(value, [
      'pant',
      'jean',
      'trouser',
      'skirt',
      'short',
      'legging',
      'chino',
      'jogger',
    ])) {
      return ClothingCategory.bottom;
    }
    if (_containsAny(value, [
      'belt',
      'bag',
      'hat',
      'scarf',
      'watch',
      'cap',
      'necklace',
      'bracelet',
      'earring',
      'glasses',
    ])) {
      return ClothingCategory.accessory;
    }
    if (_containsAny(value, [
      'shirt',
      'tshirt',
      't-shirt',
      't shirt',
      'tee',
      'blouse',
      'sweater',
      'top',
      'polo',
      'tank',
    ])) {
      return ClothingCategory.top;
    }
    return ClothingCategory.top;
  }

  String _guessPattern(String value) {
    if (_containsAny(value, ['stripe', 'striped'])) {
      return 'striped';
    }
    if (_containsAny(value, ['floral', 'flower'])) {
      return 'floral';
    }
    if (_containsAny(value, ['plaid', 'check'])) {
      return 'plaid';
    }
    if (_containsAny(value, ['print', 'graphic'])) {
      return 'printed';
    }
    return 'solid';
  }

  String _guessFabric(String value) {
    if (_containsAny(value, ['denim', 'jean'])) {
      return 'denim';
    }
    if (_containsAny(value, ['wool'])) {
      return 'wool';
    }
    if (_containsAny(value, ['linen'])) {
      return 'linen';
    }
    if (_containsAny(value, ['leather'])) {
      return 'leather';
    }
    return 'cotton';
  }

  bool _containsAny(String text, List<String> terms) {
    for (final term in terms) {
      if (text.contains(term)) {
        return true;
      }
    }
    return false;
  }

  String _normalizeCategory(String value) {
    final normalized = value
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    const map = {
      'top': 'top',
      'shirt': 'top',
      'shirt_top': 'top',
      'tshirt': 'top',
      't_shirt': 'top',
      'tee': 'top',
      'blouse': 'top',
      'sweater': 'top',
      'polo': 'top',
      'tank': 'top',
      'bottom': 'bottom',
      'pants': 'bottom',
      'pant': 'bottom',
      'trousers': 'bottom',
      'jeans': 'bottom',
      'skirt': 'bottom',
      'shorts': 'bottom',
      'leggings': 'bottom',
      'dress': 'dress',
      'outer': 'outer',
      'outerwear': 'outer',
      'jacket': 'outer',
      'coat': 'outer',
      'hoodie': 'outer',
      'blazer': 'outer',
      'shoes': 'shoes',
      'shoe': 'shoes',
      'sneakers': 'shoes',
      'boots': 'shoes',
      'sandals': 'shoes',
      'accessory': 'accessory',
      'accessories': 'accessory',
      'bag': 'accessory',
      'hat': 'accessory',
      'scarf': 'accessory',
    };

    return map[normalized] ?? 'top';
  }

  List<String> _safeStringList(dynamic value, List<String> fallback) {
    final parsed = <String>[];
    if (value is List) {
      for (final item in value) {
        final text = item.toString().trim().toLowerCase();
        if (text.isNotEmpty) {
          parsed.add(text);
        }
      }
    } else if (value is String) {
      parsed.addAll(
        value
            .split(RegExp(r'[,;/|]'))
            .map((item) => item.trim().toLowerCase())
            .where((item) => item.isNotEmpty),
      );
    } else {
      return fallback;
    }

    return parsed.isEmpty ? fallback : parsed;
  }

  String? _safeText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) {
      return null;
    }
    return text;
  }

  String _extractTextResponse(Map<String, dynamic> payload) {
    final candidates = payload['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      return '{}';
    }

    final first = candidates.first;
    if (first is! Map<String, dynamic>) {
      return '{}';
    }

    final content = first['content'];
    if (content is! Map<String, dynamic>) {
      return '{}';
    }

    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) {
      return '{}';
    }

    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is! Map<String, dynamic>) {
        continue;
      }
      final text = part['text'];
      if (text is String && text.trim().isNotEmpty) {
        if (buffer.isNotEmpty) {
          buffer.writeln();
        }
        buffer.write(text);
      }
    }

    if (buffer.isEmpty) {
      return '{}';
    }

    return buffer.toString();
  }

  String _normalizeJson(String raw) {
    final cleaned = raw.replaceAll('```json', '').replaceAll('```', '').trim();
    final firstBrace = cleaned.indexOf('{');
    final lastBrace = cleaned.lastIndexOf('}');

    if (firstBrace == -1 || lastBrace == -1 || lastBrace <= firstBrace) {
      return cleaned;
    }

    return cleaned.substring(firstBrace, lastBrace + 1);
  }

  String _mimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) {
      return 'image/png';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }

  String _capitalizeWords(String value) {
    return value
        .split(' ')
        .map((word) {
          if (word.isEmpty) {
            return word;
          }
          return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
        })
        .join(' ');
  }

  String _normalizeName(
    dynamic rawName,
    ClothingCategory category,
    List<String> colorNames,
    String fallbackName, {
    String pattern = 'solid',
  }) {
    final raw = _safeText(rawName);
    if (raw == null) {
      return _sanitizeFallbackName(fallbackName, category, colorNames, pattern);
    }

    final cleaned = raw
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty || _looksLikeCameraFileName(cleaned)) {
      return _buildNameFromCategory(category, colorNames, pattern);
    }

    final lower = cleaned.toLowerCase();
    if (lower == 'item' ||
        lower == 'image' ||
        lower == 'photo' ||
        lower == 'clothing item' ||
        lower == 'fashion item') {
      return _buildNameFromCategory(category, colorNames, pattern);
    }

    return _capitalizeWords(cleaned);
  }

  String _sanitizeFallbackName(
    String fallbackName,
    ClothingCategory category,
    List<String> colorNames,
    String pattern,
  ) {
    if (_looksLikeCameraFileName(fallbackName)) {
      return _buildNameFromCategory(category, colorNames, pattern);
    }
    return fallbackName;
  }

  bool _looksLikeCameraFileName(String value) {
    final collapsed = value.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final spaced = value.toLowerCase().trim();

    if (RegExp(r'^\d+$').hasMatch(collapsed)) {
      return true;
    }
    if (spaced.contains('whatsapp')) {
      return true;
    }
    if (RegExp(r'^img[_-]?\d').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'^pxl[_-]?\d').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'^dsc[\d_]+').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'^vid[_-]?\d').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'^mov[\d_]+').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'^photo[_-]?\d').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'^snapshot[_-]?\d').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'^screenshot').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'^mvimg').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'^(img|image|photo|dsc|pxl|mvimg|scan|screenshot)').hasMatch(collapsed) &&
        RegExp(r'\d{4,}').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'^\d{8,}').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'[._-]\d{4,}$').hasMatch(collapsed)) {
      return true;
    }
    if (collapsed.length > 36 &&
        RegExp(r'^[a-z0-9._-]+$').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(r'examplescaled').hasMatch(collapsed)) {
      return true;
    }
    return false;
  }

  String _defaultCategoryName(ClothingCategory category) {
    switch (category) {
      case ClothingCategory.top:
        return 'Top';
      case ClothingCategory.bottom:
        return 'Bottom';
      case ClothingCategory.dress:
        return 'Dress';
      case ClothingCategory.outer:
        return 'Outerwear';
      case ClothingCategory.shoes:
        return 'Shoes';
      case ClothingCategory.accessory:
        return 'Accessory';
    }
  }

  String _buildNameFromCategory(
    ClothingCategory category,
    List<String> colorNames,
    String pattern,
  ) {
    final categoryName = _defaultCategoryName(category);
    final primaryColor = colorNames.isEmpty ? '' : colorNames.first;
    final pat = pattern.trim().toLowerCase();
    final patternBit = (pat.isEmpty || pat == 'solid' || pat == 'other')
        ? ''
        : '${_capitalizeWords(pat)} ';
    if (primaryColor.isEmpty || primaryColor == 'neutral') {
      final base = '$patternBit$categoryName'.trim();
      return base.isEmpty ? categoryName : base;
    }
    final colorBit = '${_capitalizeWords(primaryColor)} ';
    return '$colorBit$patternBit$categoryName'.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  List<String> _normalizeColorList(dynamic value, List<String> fallback) {
    final rawValues = _safeStringList(value, fallback);
    final normalized = <String>[];
    for (final item in rawValues) {
      final color = _normalizeColor(item);
      if (color.isEmpty || normalized.contains(color)) {
        continue;
      }
      normalized.add(color);
      if (normalized.length == 4) {
        break;
      }
    }
    return normalized.isEmpty ? fallback : normalized;
  }

  String _normalizeColor(String value) {
    final lower = value.toLowerCase().trim();
    if (lower.isEmpty) {
      return '';
    }
    if (lower.contains('navy')) {
      return 'navy';
    }
    if (lower.contains('blue')) {
      return 'blue';
    }
    if (lower.contains('black')) {
      return 'black';
    }
    if (lower.contains('white')) {
      return 'white';
    }
    if (lower.contains('grey') || lower.contains('gray')) {
      return 'gray';
    }
    if (lower.contains('beige') || lower.contains('cream')) {
      return 'beige';
    }
    if (lower.contains('brown') || lower.contains('tan')) {
      return 'brown';
    }
    if (lower.contains('green') || lower.contains('olive') || lower.contains('khaki')) {
      return lower.contains('olive') || lower.contains('khaki') ? 'olive' : 'green';
    }
    if (lower.contains('red') || lower.contains('burgundy') || lower.contains('maroon')) {
      return lower.contains('burgundy') || lower.contains('maroon') ? 'burgundy' : 'red';
    }
    if (lower.contains('pink')) {
      return 'pink';
    }
    if (lower.contains('purple') || lower.contains('violet')) {
      return 'purple';
    }
    if (lower.contains('yellow') || lower.contains('gold')) {
      return 'yellow';
    }
    if (lower.contains('orange')) {
      return 'orange';
    }
    return lower.split(' ').first;
  }

  String _normalizePattern(String value) {
    final lower = value.toLowerCase().trim();
    if (_containsAny(lower, ['stripe', 'striped'])) {
      return 'striped';
    }
    if (_containsAny(lower, ['plaid', 'check', 'checked'])) {
      return 'plaid';
    }
    if (_containsAny(lower, ['floral', 'flower'])) {
      return 'floral';
    }
    if (_containsAny(lower, ['print', 'graphic', 'logo', 'patterned'])) {
      return 'printed';
    }
    if (_containsAny(lower, ['solid', 'plain'])) {
      return 'solid';
    }
    return lower.isEmpty ? 'solid' : lower;
  }

  String _normalizeFabric(String value) {
    final lower = value.toLowerCase().trim();
    if (_containsAny(lower, ['cotton'])) {
      return 'cotton';
    }
    if (_containsAny(lower, ['denim', 'jean'])) {
      return 'denim';
    }
    if (_containsAny(lower, ['wool'])) {
      return 'wool';
    }
    if (_containsAny(lower, ['linen'])) {
      return 'linen';
    }
    if (_containsAny(lower, ['leather', 'suede'])) {
      return 'leather';
    }
    if (_containsAny(lower, ['polyester', 'nylon', 'spandex', 'synthetic'])) {
      return 'synthetic';
    }
    return lower.isEmpty ? 'cotton' : lower;
  }

  List<String> _normalizeSeasons(List<String> values) {
    final normalized = <String>[];
    for (final value in values) {
      var item = value.trim().toLowerCase();
      if (item == 'fall') {
        item = 'autumn';
      }
      if (item == 'all season' || item == 'all seasons' || item == 'any') {
        item = 'all';
      }
      if (!const {'summer', 'winter', 'spring', 'autumn', 'all'}.contains(item)) {
        continue;
      }
      if (!normalized.contains(item)) {
        normalized.add(item);
      }
    }
    return normalized.isEmpty ? const ['all'] : normalized;
  }

  List<String> _normalizeOccasions(List<String> values) {
    final normalized = <String>[];
    for (final value in values) {
      var item = value.trim().toLowerCase();
      if (item == 'office') {
        item = 'work';
      }
      if (item == 'gym' || item == 'fitness') {
        item = 'sport';
      }
      if (item == 'everyday') {
        item = 'daily';
      }
      if (!const {'daily', 'work', 'party', 'formal', 'sport', 'date', 'travel'}
          .contains(item)) {
        continue;
      }
      if (!normalized.contains(item)) {
        normalized.add(item);
      }
    }
    return normalized.isEmpty ? const ['daily'] : normalized;
  }

  List<String> _normalizeStyleTags(List<String> values) {
    final normalized = <String>[];
    for (final value in values) {
      final item = value.trim().toLowerCase();
      if (item.isEmpty || normalized.contains(item)) {
        continue;
      }
      normalized.add(item);
      if (normalized.length == 4) {
        break;
      }
    }
    return normalized.isEmpty ? const ['casual'] : normalized;
  }

  String get _analysisPrompt => '''
You are a fashion metadata extraction assistant.
Analyze ONLY the main garment visible in the photo (ignore background, floor, hangers, hands, and file metadata).
Return STRICT JSON only.

Expected JSON format:
{
  "name": "short item name",
  "category": "top|bottom|dress|outer|shoes|accessory",
  "colors": ["color1", "color2"],
  "pattern": "solid|striped|plaid|floral|printed|other",
  "fabric": "cotton|denim|wool|linen|leather|synthetic|other",
  "seasons": ["summer", "winter", "spring", "autumn", "all"],
  "occasions": ["daily", "work", "party", "formal", "sport", "date", "travel"],
  "styleTags": ["casual", "minimal", "chic", "streetwear", "classic"]
}

Rules:
- "colors": list the dominant garment colors you SEE on the fabric (not the filename, not the wall behind it). Max 4.
- "pattern": describe prints or repeats you SEE (stripes, checks, florals, logos, graphics). Use "solid" only if the surface is visually plain.
- "name": short human label combining garment type + key color/pattern (examples: "navy striped tee", "beige chino pants", "black leather sneakers").
- Never copy phone filenames, timestamps, IMG/PXL/DSC codes, WhatsApp labels, or random ids into "name".
- Keep values concise.
- Use lowercase values for arrays.
- Return valid JSON only.
''';
}
