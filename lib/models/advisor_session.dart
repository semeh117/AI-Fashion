import 'outfit_suggestion.dart';
import 'weather_info.dart';

class AdvisorSession {
  const AdvisorSession({
    required this.weather,
    required this.suggestions,
    required this.generatedAt,
    required this.usedFallback,
    required this.source,
    required this.summary,
  });

  final WeatherInfo weather;
  final List<OutfitSuggestion> suggestions;
  final DateTime generatedAt;
  final bool usedFallback;
  final String source;
  final String summary;
}

