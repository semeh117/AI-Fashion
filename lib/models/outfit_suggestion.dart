class OutfitSuggestion {
  const OutfitSuggestion({
    required this.id,
    required this.title,
    required this.reason,
    required this.colorHarmony,
    required this.styleTips,
    required this.confidence,
    required this.itemIds,
    required this.context,
    required this.weatherSummary,
    required this.source,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String reason;
  final String colorHarmony;
  final String styleTips;
  final double confidence;
  final List<String> itemIds;
  final String context;
  final String weatherSummary;
  final String source;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'reason': reason,
      'colorHarmony': colorHarmony,
      'styleTips': styleTips,
      'confidence': confidence,
      'itemIds': itemIds,
      'context': context,
      'weatherSummary': weatherSummary,
      'source': source,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory OutfitSuggestion.fromJson(Map<String, dynamic> json) {
    return OutfitSuggestion(
      id: json['id'] as String,
      title: json['title'] as String,
      reason: json['reason'] as String,
      colorHarmony: json['colorHarmony'] as String,
      styleTips: json['styleTips'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      itemIds: (json['itemIds'] as List<dynamic>)
          .map((item) => item.toString())
          .toList(),
      context: json['context'] as String,
      weatherSummary: json['weatherSummary'] as String,
      source: json['source'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

