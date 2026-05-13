class AppConstants {
  const AppConstants._();

  static const String appName = 'AI Fashion Advisor';
  static const String geminiModel = 'gemini-2.0-flash';
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  static const String openMeteoForecastUrl =
      'https://api.open-meteo.com/v1/forecast';
  static const String openMeteoGeocodingUrl =
      'https://geocoding-api.open-meteo.com/v1/search';

  static const Duration networkTimeout = Duration(seconds: 25);
  static const int maxHistoryItems = 120;
}

