class UserPreferences {
  const UserPreferences({
    required this.city,
    required this.styleGoal,
    required this.preferredOccasion,
    required this.bodyType,
    required this.languageCode,
    required this.geminiApiKey,
  });

  final String city;
  final String styleGoal;
  final String preferredOccasion;
  final String bodyType;
  final String languageCode;
  final String geminiApiKey;

  factory UserPreferences.initial() {
    return const UserPreferences(
      city: 'Lagos',
      styleGoal: 'smart casual',
      preferredOccasion: 'daily',
      bodyType: 'rectangle',
      languageCode: 'fr',
      geminiApiKey: '',
    );
  }

  UserPreferences copyWith({
    String? city,
    String? styleGoal,
    String? preferredOccasion,
    String? bodyType,
    String? languageCode,
    String? geminiApiKey,
  }) {
    return UserPreferences(
      city: city ?? this.city,
      styleGoal: styleGoal ?? this.styleGoal,
      preferredOccasion: preferredOccasion ?? this.preferredOccasion,
      bodyType: bodyType ?? this.bodyType,
      languageCode: languageCode ?? this.languageCode,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'city': city,
      'styleGoal': styleGoal,
      'preferredOccasion': preferredOccasion,
      'bodyType': bodyType,
      'languageCode': languageCode,
      'geminiApiKey': geminiApiKey,
    };
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      city: json['city'] as String? ?? 'Lagos',
      styleGoal: json['styleGoal'] as String? ?? 'smart casual',
      preferredOccasion: json['preferredOccasion'] as String? ?? 'daily',
      bodyType: json['bodyType'] as String? ?? 'rectangle',
      languageCode: json['languageCode'] as String? ?? 'fr',
      geminiApiKey: json['geminiApiKey'] as String? ?? '',
    );
  }
}

