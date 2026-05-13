class WeatherInfo {
  const WeatherInfo({
    required this.city,
    required this.temperatureC,
    required this.weatherCode,
    required this.description,
    required this.fetchedAt,
  });

  final String city;
  final double temperatureC;
  final int weatherCode;
  final String description;
  final DateTime fetchedAt;

  bool get isCold => temperatureC < 15;

  bool get isHot => temperatureC >= 28;

  String get weatherMood {
    if (isCold) {
      return 'cold';
    }

    if (isHot) {
      return 'hot';
    }

    return 'mild';
  }

  Map<String, dynamic> toJson() {
    return {
      'city': city,
      'temperatureC': temperatureC,
      'weatherCode': weatherCode,
      'description': description,
      'fetchedAt': fetchedAt.toIso8601String(),
    };
  }

  factory WeatherInfo.fromJson(Map<String, dynamic> json) {
    return WeatherInfo(
      city: json['city'] as String,
      temperatureC: (json['temperatureC'] as num).toDouble(),
      weatherCode: json['weatherCode'] as int,
      description: json['description'] as String,
      fetchedAt: DateTime.parse(json['fetchedAt'] as String),
    );
  }
}

