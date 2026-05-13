import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/network/network_info.dart';
import '../../../models/clothing_item.dart';
import '../../../models/outfit_suggestion.dart';
import '../../../models/user_preferences.dart';
import '../../../models/weather_info.dart';

class FashionAdvisorResult {
  const FashionAdvisorResult({
    required this.suggestions,
    required this.usedFallback,
    required this.source,
    required this.summary,
  });

  final List<OutfitSuggestion> suggestions;
  final bool usedFallback;
  final String source;
  final String summary;
}

class GeminiFashionService {
  const GeminiFashionService(this._dio, this._networkInfo, this._uuid);

  final Dio _dio;
  final NetworkInfo _networkInfo;
  final Uuid _uuid;

  Future<FashionAdvisorResult> generateOutfits({
    required List<ClothingItem> wardrobe,
    required WeatherInfo weather,
    required UserPreferences preferences,
  }) async {
    final languageCode = _normalizeLanguage(preferences.languageCode);

    if (wardrobe.length < 3) {
      throw ValidationException(_tr(languageCode, 'need_three_items'));
    }

    if (preferences.geminiApiKey.trim().isEmpty) {
      final fallback = _localFallback(
        wardrobe,
        weather,
        preferences,
        languageCode,
      );
      return FashionAdvisorResult(
        suggestions: fallback,
        usedFallback: true,
        source: 'local-rule-engine',
        summary: _tr(languageCode, 'fallback_no_key'),
      );
    }

    if (!await _networkInfo.isConnected) {
      final fallback = _localFallback(
        wardrobe,
        weather,
        preferences,
        languageCode,
      );
      return FashionAdvisorResult(
        suggestions: fallback,
        usedFallback: true,
        source: 'local-offline',
        summary: _tr(languageCode, 'fallback_offline'),
      );
    }

    final endpoint =
        '${AppConstants.geminiBaseUrl}/${AppConstants.geminiModel}:generateContent';

    final parts = <Map<String, dynamic>>[
      {
        'text': _buildPrompt(
          wardrobe: wardrobe,
          weather: weather,
          preferences: preferences,
          languageCode: languageCode,
        ),
      },
    ];

    for (final item in wardrobe.take(6)) {
      final file = File(item.imagePath);
      if (!file.existsSync()) {
        continue;
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        continue;
      }

      parts.add(
        {
          'text': 'Wardrobe image ${item.id} (${item.category.name})',
        },
      );
      parts.add(
        {
          'inline_data': {
            'mime_type': _mimeType(item.imagePath),
            'data': base64Encode(bytes),
          },
        },
      );
    }

    final requestBody = {
      'contents': [
        {
          'role': 'user',
          'parts': parts,
        },
      ],
      'generationConfig': {
        'temperature': 0.4,
        'responseMimeType': 'application/json',
      },
    };

    try {
      final response = await _dio.post(
        endpoint,
        queryParameters: {'key': preferences.geminiApiKey.trim()},
        data: requestBody,
      );

      if ((response.statusCode ?? 500) >= 400) {
        throw ApiException('Gemini API error (${response.statusCode}).');
      }

      final payload = response.data as Map<String, dynamic>;
      final textResponse = _extractTextResponse(payload);
      final decoded = jsonDecode(_normalizeJson(textResponse));

      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('Invalid AI response format.');
      }

      final outfitsRaw = (decoded['outfits'] as List<dynamic>?) ?? [];
      if (outfitsRaw.isEmpty) {
        throw const ApiException('AI returned no outfits.');
      }

      final suggestions = <OutfitSuggestion>[];
      final outfitsList = outfitsRaw.take(4).toList();
      for (var i = 0; i < outfitsList.length; i++) {
        final item = outfitsList[i];
        if (item is! Map<String, dynamic>) {
          continue;
        }

        final parsed = _parseOutfit(
          raw: item,
          wardrobe: wardrobe,
          weather: weather,
          preferences: preferences,
          languageCode: languageCode,
          outfitIndex: i,
        );
        suggestions.add(parsed);
      }

      if (suggestions.isEmpty) {
        throw const ApiException('AI response could not be parsed into outfits.');
      }

      final summary = (decoded['summary'] ?? '').toString().trim();

      return FashionAdvisorResult(
        suggestions: suggestions,
        usedFallback: false,
        source: 'gemini-api',
        summary: summary.isEmpty
            ? _tr(languageCode, 'ai_summary_default')
            : summary,
      );
    } on DioException catch (error) {
      final fallback = _localFallback(
        wardrobe,
        weather,
        preferences,
        languageCode,
      );
      return FashionAdvisorResult(
        suggestions: fallback,
        usedFallback: true,
        source: 'local-timeout',
        summary:
            '${_tr(languageCode, 'fallback_network_error')}: ${error.type.name}.',
      );
    } on AppException catch (error) {
      final fallback = _localFallback(
        wardrobe,
        weather,
        preferences,
        languageCode,
      );
      return FashionAdvisorResult(
        suggestions: fallback,
        usedFallback: true,
        source: 'local-api-fallback',
        summary: '${_tr(languageCode, 'fallback_api_error')}: ${error.message}',
      );
    } on FormatException {
      final fallback = _localFallback(
        wardrobe,
        weather,
        preferences,
        languageCode,
      );
      return FashionAdvisorResult(
        suggestions: fallback,
        usedFallback: true,
        source: 'local-parse-fallback',
        summary: _tr(languageCode, 'fallback_parse_error'),
      );
    }
  }

  String _buildPrompt({
    required List<ClothingItem> wardrobe,
    required WeatherInfo weather,
    required UserPreferences preferences,
    required String languageCode,
  }) {
    final wardrobeLines = wardrobe
        .map(
          (item) =>
              '- id:${item.id}, name:${item.name}, category:${item.category.name}, colors:${item.colorNames.join('/')}, pattern:${item.pattern}, fabric:${item.fabric}, seasons:${item.seasons.join('/')}, occasions:${item.occasions.join('/')}, style_tags:${item.styleTags.join('/')}',
        )
        .join('\n');

    return '''
You are an expert fashion advisor.
Target language: ${_languageName(languageCode)} (code: $languageCode).
All textual output fields MUST be in this language only.
Weather now: ${weather.temperatureC.toStringAsFixed(1)}C, ${weather.description}.
Preferred style: ${preferences.styleGoal}.
Preferred occasion: ${preferences.preferredOccasion}.
Body type: ${preferences.bodyType}.

Wardrobe items:
$wardrobeLines

Task:
- Suggest 3 or 4 daily outfits.
- Each outfit must fit weather and preferred style.
- Use item ids from the wardrobe.
- Keep confidence between 0 and 1.
- Each outfit "title" must be a distinctive short phrase (about 3 to 8 words) that evokes mood, silhouette, or occasion.
- Never use numbered placeholders in titles (for example: "Outfit 1", "Look #2", "Option 3", "Style 1", "#4").
- Return STRICT JSON only, no markdown.

JSON schema:
{
  "summary": "short sentence",
  "outfits": [
    {
      "title": "string",
      "reason": "string",
      "colorHarmony": "string",
      "styleTips": "string",
      "confidence": 0.0,
      "itemIds": ["item-id-1", "item-id-2"],
      "context": "string"
    }
  ]
}
''';
  }

  OutfitSuggestion _parseOutfit({
    required Map<String, dynamic> raw,
    required List<ClothingItem> wardrobe,
    required WeatherInfo weather,
    required UserPreferences preferences,
    required String languageCode,
    required int outfitIndex,
  }) {
    final allIds = wardrobe.map((item) => item.id).toSet();
    final itemIds = ((raw['itemIds'] as List<dynamic>?) ?? [])
        .map((item) => item.toString())
        .where(allIds.contains)
        .toSet()
        .toList();

    final normalizedItemIds =
        itemIds.isEmpty ? _pickFallbackIds(wardrobe, weather) : itemIds;

    final resolvedTitle = _finalizeOutfitTitle(
      rawTitle: _safeText(raw['title']),
      outfitIndex: outfitIndex,
      itemIds: normalizedItemIds,
      wardrobe: wardrobe,
      weather: weather,
      preferences: preferences,
      languageCode: languageCode,
    );

    return OutfitSuggestion(
      id: _uuid.v4(),
      title: resolvedTitle,
      reason: _safeText(raw['reason']) ?? _tr(languageCode, 'reason_default'),
      colorHarmony: _safeText(raw['colorHarmony']) ??
          _tr(languageCode, 'color_default'),
      styleTips: _safeText(raw['styleTips']) ?? _tr(languageCode, 'tips_default'),
      confidence: _safeConfidence(raw['confidence']),
      itemIds: normalizedItemIds,
      context: _safeText(raw['context']) ?? preferences.preferredOccasion,
      weatherSummary:
          '${weather.description} ${weather.temperatureC.toStringAsFixed(0)}C',
      source: 'gemini-api',
      createdAt: DateTime.now(),
    );
  }

  String _finalizeOutfitTitle({
    required String? rawTitle,
    required int outfitIndex,
    required List<String> itemIds,
    required List<ClothingItem> wardrobe,
    required WeatherInfo weather,
    required UserPreferences preferences,
    required String languageCode,
  }) {
    final trimmed = rawTitle?.trim();
    if (trimmed != null &&
        trimmed.isNotEmpty &&
        !_isGenericOutfitTitle(trimmed, languageCode)) {
      return trimmed;
    }
    return _synthesizeCreativeTitle(
      outfitIndex: outfitIndex,
      itemIds: itemIds,
      wardrobe: wardrobe,
      weather: weather,
      preferences: preferences,
      languageCode: languageCode,
    );
  }

  bool _isGenericOutfitTitle(String title, String languageCode) {
    final t = title.trim().toLowerCase();
    if (t.isEmpty) {
      return true;
    }
    if (RegExp(r'^outfit\s*#?\s*\d+$').hasMatch(t)) {
      return true;
    }
    if (RegExp(r'^outfit\s*\d+$').hasMatch(t)) {
      return true;
    }
    if (RegExp(r'^look\s*#?\s*\d+$').hasMatch(t)) {
      return true;
    }
    if (RegExp(r'^look\s*\d+$').hasMatch(t)) {
      return true;
    }
    if (RegExp(r'^combination\s*#?\s*\d+$').hasMatch(t)) {
      return true;
    }
    if (RegExp(r'^option\s*#?\s*\d+$').hasMatch(t)) {
      return true;
    }
    if (RegExp(r'^style\s*#?\s*\d+$').hasMatch(t)) {
      return true;
    }
    if (RegExp(r'^#\s*\d+$').hasMatch(t)) {
      return true;
    }
    if (RegExp(r'^look\s+[abcd]$').hasMatch(t)) {
      return true;
    }
    final localizedDay = _tr(languageCode, 'outfit_of_day').toLowerCase();
    if (t == localizedDay) {
      return false;
    }
    if (t == 'outfit 1' || t == 'outfit1') {
      return true;
    }
    return false;
  }

  String _synthesizeCreativeTitle({
    required int outfitIndex,
    required List<String> itemIds,
    required List<ClothingItem> wardrobe,
    required WeatherInfo weather,
    required UserPreferences preferences,
    required String languageCode,
  }) {
    final items = <ClothingItem>[];
    for (final id in itemIds) {
      for (final piece in wardrobe) {
        if (piece.id == id) {
          items.add(piece);
          break;
        }
      }
      if (items.length >= 2) {
        break;
      }
    }

    final moods = _creativeMoods(languageCode, weather);
    final mood = moods[outfitIndex.abs() % moods.length];
    final styleHint = preferences.styleGoal.trim().isEmpty
        ? ''
        : ' · ${_truncateWords(preferences.styleGoal, 4)}';

    if (items.isEmpty) {
      return '${_tr(languageCode, 'creative_look_anchor')} $mood$styleHint'.trim();
    }
    if (items.length == 1) {
      final name = _truncateWords(items.first.name, 5);
      return '$name · $mood$styleHint'.trim();
    }
    final a = _truncateWords(items[0].name, 4);
    final b = _truncateWords(items[1].name, 4);
    return '$a × $b · $mood$styleHint'.trim();
  }

  List<String> _creativeMoods(String languageCode, WeatherInfo weather) {
    final cold = weather.isCold;
    return switch (_normalizeLanguage(languageCode)) {
      'fr' => cold
          ? const [
              'ligne graphique nette',
              'nuance studio calme',
              'rythme urbain doux',
              'hiver structure',
              'contraste chic',
              'silhouette protectrice',
            ]
          : const [
              'fraicheur solaire',
              'esprit week-end',
              'elegance legere',
              'couleur plein air',
              'mouvement aerien',
              'tenue de midi',
            ],
      'de' => cold
          ? const [
              'klare Silhouette',
              'ruhiger Studio-Look',
              'weicher City-Puls',
              'strukturierter Winter',
              'chic kontrastreich',
              'geschuetzte Linie',
            ]
          : const [
              'sonnige Leichtigkeit',
              'Weekend-Gefuehl',
              'luftige Eleganz',
              'Farbe im Freien',
              'bewegter Schnitt',
              'Mittags-Look',
            ],
      'es' => cold
          ? const [
              'linea grafica limpia',
              'tono studio sereno',
              'ritmo urbano suave',
              'invierno estructurado',
              'contraste chic',
              'silueta protectora',
            ]
          : const [
              'brisa soleada',
              'espiritu weekend',
              'elegancia ligera',
              'color al aire libre',
              'corte areo',
              'look de mediodia',
            ],
      _ => cold
          ? const [
              'crisp graphic line',
              'quiet studio polish',
              'soft city tempo',
              'structured winter cue',
              'chic contrast beat',
              'sheltered silhouette',
            ]
          : const [
              'sunlit ease',
              'weekend drift',
              'airy polish',
              'open-air color pop',
              'light movement',
              'midday clarity',
            ],
    };
  }

  String _truncateWords(String value, int maxWords) {
    final parts =
        value.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (parts.length <= maxWords) {
      return parts.join(' ');
    }
    return '${parts.take(maxWords).join(' ')}…';
  }

  List<OutfitSuggestion> _localFallback(
    List<ClothingItem> wardrobe,
    WeatherInfo weather,
    UserPreferences preferences,
    String languageCode,
  ) {
    final picks = <List<String>>[];

    final tops =
        wardrobe.where((item) => item.category == ClothingCategory.top).toList();
    final bottoms = wardrobe
        .where((item) => item.category == ClothingCategory.bottom)
        .toList();
    final dresses =
        wardrobe.where((item) => item.category == ClothingCategory.dress).toList();
    final shoes =
        wardrobe.where((item) => item.category == ClothingCategory.shoes).toList();
    final outers =
        wardrobe.where((item) => item.category == ClothingCategory.outer).toList();

    if (dresses.isNotEmpty) {
      final combo = <String>[dresses.first.id];
      if (weather.isCold && outers.isNotEmpty) {
        combo.add(outers.first.id);
      }
      if (shoes.isNotEmpty) {
        combo.add(shoes.first.id);
      }
      picks.add(combo);
    }

    if (tops.isNotEmpty && bottoms.isNotEmpty) {
      final combo = <String>[tops.first.id, bottoms.first.id];
      if (weather.isCold && outers.isNotEmpty) {
        combo.add(outers.first.id);
      }
      if (shoes.isNotEmpty) {
        combo.add(shoes.first.id);
      }
      picks.add(combo);
    }

    if (picks.isEmpty) {
      picks.add(wardrobe.take(3).map((item) => item.id).toList());
    }

    final random = Random();

    return picks.take(3).toList().asMap().entries.map((entry) {
      final index = entry.key;
      final ids = entry.value;
      final reason = _tr(languageCode, 'local_reason')
          .replaceAll('{occasion}', preferences.preferredOccasion)
          .replaceAll('{weather}', weather.weatherMood);

      return OutfitSuggestion(
        id: _uuid.v4(),
        title: _synthesizeCreativeTitle(
          outfitIndex: index,
          itemIds: ids,
          wardrobe: wardrobe,
          weather: weather,
          preferences: preferences,
          languageCode: languageCode,
        ),
        reason: reason,
        colorHarmony: weather.isCold
            ? _tr(languageCode, 'local_color_cold')
            : _tr(languageCode, 'local_color_warm'),
        styleTips: weather.isCold
            ? _tr(languageCode, 'local_tip_cold')
            : _tr(languageCode, 'local_tip_warm'),
        confidence: 0.62 + random.nextDouble() * 0.28,
        itemIds: ids,
        context: preferences.preferredOccasion,
        weatherSummary:
            '${weather.description} ${weather.temperatureC.toStringAsFixed(0)}C',
        source: 'local-fallback',
        createdAt: DateTime.now(),
      );
    }).toList();
  }

  List<String> _pickFallbackIds(List<ClothingItem> wardrobe, WeatherInfo weather) {
    final sorted = [...wardrobe];
    sorted.sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final selected = <String>[];
    final top =
        sorted.where((item) => item.category == ClothingCategory.top).firstOrNull;
    final bottom = sorted
        .where((item) => item.category == ClothingCategory.bottom)
        .firstOrNull;
    final dress = sorted
        .where((item) => item.category == ClothingCategory.dress)
        .firstOrNull;
    final outer = sorted
        .where((item) => item.category == ClothingCategory.outer)
        .firstOrNull;
    final shoes = sorted
        .where((item) => item.category == ClothingCategory.shoes)
        .firstOrNull;

    if (dress != null) {
      selected.add(dress.id);
    } else {
      if (top != null) {
        selected.add(top.id);
      }
      if (bottom != null) {
        selected.add(bottom.id);
      }
    }

    if (weather.isCold && outer != null) {
      selected.add(outer.id);
    }

    if (shoes != null) {
      selected.add(shoes.id);
    }

    if (selected.isEmpty) {
      return sorted.take(3).map((item) => item.id).toList();
    }

    return selected;
  }

  String _extractTextResponse(Map<String, dynamic> payload) {
    final candidates = payload['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const ApiException('Gemini returned no candidates.');
    }

    final first = candidates.first;
    if (first is! Map<String, dynamic>) {
      throw const ApiException('Invalid Gemini candidate.');
    }

    final content = first['content'];
    if (content is! Map<String, dynamic>) {
      throw const ApiException('Invalid Gemini content.');
    }

    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) {
      throw const ApiException('Gemini response is empty.');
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
      throw const ApiException('Gemini text output is missing.');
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

  double _safeConfidence(dynamic value) {
    final parsed = switch (value) {
      num v => v.toDouble(),
      String v => double.tryParse(v) ?? 0.65,
      _ => 0.65,
    };

    return parsed.clamp(0.0, 1.0).toDouble();
  }

  String? _safeText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) {
      return null;
    }
    return text;
  }

  String _normalizeLanguage(String value) {
    const supported = {'fr', 'en', 'de', 'es'};
    final normalized = value.trim().toLowerCase();
    return supported.contains(normalized) ? normalized : 'en';
  }

  String _languageName(String code) {
    return switch (code) {
      'fr' => 'French',
      'de' => 'German',
      'es' => 'Spanish',
      _ => 'English',
    };
  }

  String _tr(String code, String key) {
    const dictionary = {
      'en': {
        'need_three_items': 'Add at least 3 clothing items to generate outfits.',
        'fallback_no_key':
            'Free mode active. Add a Gemini API key in Settings for full AI recommendations.',
        'fallback_offline': 'No internet connection. Local recommendations were used.',
        'fallback_network_error': 'Local fallback activated after a network error',
        'fallback_api_error': 'Local fallback activated after an API error',
        'fallback_parse_error': 'AI response was not valid JSON. Local fallback was used.',
        'ai_summary_default': 'Outfits generated by Gemini.',
        'outfit_of_day': 'Outfit of the day',
        'reason_default': 'Selection adapted to your day.',
        'color_default': 'Balanced color palette.',
        'tips_default': 'Add a light accessory to finish the look.',
        'local_reason': 'Locally generated for {occasion} with {weather} weather.',
        'local_color_cold': 'Use deeper tones for better harmony in cold weather.',
        'local_color_warm': 'Use lighter tones for a fresh and clean look.',
        'local_tip_cold': 'Add a warm layer and one structured piece.',
        'local_tip_warm': 'Prefer breathable fabrics and lighter layers.',
        'creative_look_anchor': 'Curated look',
      },
      'fr': {
        'need_three_items': 'Ajoute au moins 3 vetements pour generer des outfits.',
        'fallback_no_key':
            'Mode gratuit actif. Ajoute une cle API Gemini dans Settings pour des recommandations IA completes.',
        'fallback_offline': 'Pas de connexion internet. Recommandations locales utilisees.',
        'fallback_network_error': 'Fallback local active apres une erreur reseau',
        'fallback_api_error': 'Fallback local active apres une erreur API',
        'fallback_parse_error':
            'La reponse IA n etait pas en JSON valide. Fallback local utilise.',
        'ai_summary_default': 'Outfits generes par Gemini.',
        'outfit_of_day': 'Outfit du jour',
        'reason_default': 'Selection adaptee a ta journee.',
        'color_default': 'Palette de couleurs equilibree.',
        'tips_default': 'Ajoute un accessoire leger pour finaliser le look.',
        'local_reason': 'Genere localement pour {occasion} avec meteo {weather}.',
        'local_color_cold': 'Utilise des tons plus profonds pour le froid.',
        'local_color_warm': 'Utilise des tons plus legers pour un rendu frais.',
        'local_tip_cold': 'Ajoute une couche chaude et une piece structuree.',
        'local_tip_warm': 'Choisis des matieres respirantes et legeres.',
        'creative_look_anchor': 'Ligne composee',
      },
      'de': {
        'need_three_items': 'Fuege mindestens 3 Kleidungsstuecke hinzu, um Outfits zu erstellen.',
        'fallback_no_key':
            'Kostenloser Modus aktiv. Fuege einen Gemini API Key in den Einstellungen hinzu fuer volle KI-Empfehlungen.',
        'fallback_offline':
            'Keine Internetverbindung. Lokale Empfehlungen wurden verwendet.',
        'fallback_network_error':
            'Lokaler Fallback wurde nach einem Netzwerkfehler aktiviert',
        'fallback_api_error':
            'Lokaler Fallback wurde nach einem API-Fehler aktiviert',
        'fallback_parse_error':
            'KI Antwort war kein gueltiges JSON. Lokaler Fallback wurde verwendet.',
        'ai_summary_default': 'Outfits wurden von Gemini erzeugt.',
        'outfit_of_day': 'Outfit des Tages',
        'reason_default': 'Auswahl passend fuer deinen Tag.',
        'color_default': 'Ausgewogene Farbpalette.',
        'tips_default': 'Fuege ein leichtes Accessoire fuer den Abschluss hinzu.',
        'local_reason': 'Lokal erstellt fuer {occasion} bei {weather} Wetter.',
        'local_color_cold': 'Nutze tiefere Toene fuer kaltes Wetter.',
        'local_color_warm': 'Nutze hellere Toene fuer einen frischen Look.',
        'local_tip_cold': 'Fuege eine warme Schicht und ein strukturiertes Teil hinzu.',
        'local_tip_warm': 'Bevorzuge atmungsaktive Stoffe und leichtere Schichten.',
        'creative_look_anchor': 'Kuratierte Linie',
      },
      'es': {
        'need_three_items':
            'Agrega al menos 3 prendas para generar combinaciones.',
        'fallback_no_key':
            'Modo gratis activo. Agrega una clave API de Gemini en Settings para recomendaciones IA completas.',
        'fallback_offline':
            'Sin conexion a internet. Se usaron recomendaciones locales.',
        'fallback_network_error':
            'Fallback local activado despues de un error de red',
        'fallback_api_error':
            'Fallback local activado despues de un error de API',
        'fallback_parse_error':
            'La respuesta de IA no fue JSON valido. Se uso fallback local.',
        'ai_summary_default': 'Outfits generados por Gemini.',
        'outfit_of_day': 'Outfit del dia',
        'reason_default': 'Seleccion adaptada a tu dia.',
        'color_default': 'Paleta de color equilibrada.',
        'tips_default': 'Agrega un accesorio ligero para terminar el look.',
        'local_reason': 'Generado localmente para {occasion} con clima {weather}.',
        'local_color_cold': 'Usa tonos mas profundos para clima frio.',
        'local_color_warm': 'Usa tonos mas ligeros para un look fresco.',
        'local_tip_cold': 'Agrega una capa caliente y una pieza estructurada.',
        'local_tip_warm': 'Prefiere telas transpirables y capas ligeras.',
        'creative_look_anchor': 'Linea curada',
      },
    };

    final langMap = dictionary[code] ?? dictionary['en']!;
    return langMap[key] ?? dictionary['en']![key] ?? key;
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
