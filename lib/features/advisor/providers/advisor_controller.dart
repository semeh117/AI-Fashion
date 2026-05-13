import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exceptions.dart';
import '../../../core/providers/core_providers.dart';
import '../../../models/outfit_suggestion.dart';
import '../../../models/weather_info.dart';
import '../../auth/providers/auth_controller.dart';
import '../../settings/providers/preferences_controller.dart';
import '../../wardrobe/providers/wardrobe_controller.dart';
import '../data/gemini_fashion_service.dart';
import '../data/open_meteo_service.dart';
import 'outfit_history_controller.dart';

final weatherServiceProvider = Provider<OpenMeteoService>((ref) {
  return OpenMeteoService(
    ref.watch(dioProvider),
    ref.watch(networkInfoProvider),
    ref.watch(sharedPreferencesProvider),
  );
});

final geminiFashionServiceProvider = Provider<GeminiFashionService>((ref) {
  return GeminiFashionService(
    ref.watch(dioProvider),
    ref.watch(networkInfoProvider),
    ref.watch(uuidProvider),
  );
});

final advisorControllerProvider =
    NotifierProvider<AdvisorController, AdvisorUiState>(AdvisorController.new);

class AdvisorUiState {
  const AdvisorUiState({
    required this.isLoading,
    required this.suggestions,
    this.weather,
    this.error,
    this.summary,
    this.source,
    this.usedFallback = false,
    this.generatedAt,
  });

  final bool isLoading;
  final WeatherInfo? weather;
  final List<OutfitSuggestion> suggestions;
  final String? error;
  final String? summary;
  final String? source;
  final bool usedFallback;
  final DateTime? generatedAt;

  factory AdvisorUiState.initial() {
    return const AdvisorUiState(
      isLoading: false,
      suggestions: [],
      weather: null,
      error: null,
      summary: null,
      source: null,
      usedFallback: false,
      generatedAt: null,
    );
  }

  AdvisorUiState copyWith({
    bool? isLoading,
    WeatherInfo? weather,
    List<OutfitSuggestion>? suggestions,
    String? error,
    bool clearError = false,
    String? summary,
    String? source,
    bool? usedFallback,
    DateTime? generatedAt,
  }) {
    return AdvisorUiState(
      isLoading: isLoading ?? this.isLoading,
      weather: weather ?? this.weather,
      suggestions: suggestions ?? this.suggestions,
      error: clearError ? null : (error ?? this.error),
      summary: summary ?? this.summary,
      source: source ?? this.source,
      usedFallback: usedFallback ?? this.usedFallback,
      generatedAt: generatedAt ?? this.generatedAt,
    );
  }
}

class AdvisorController extends Notifier<AdvisorUiState> {
  OpenMeteoService get _weatherService => ref.read(weatherServiceProvider);

  GeminiFashionService get _fashionService =>
      ref.read(geminiFashionServiceProvider);

  @override
  AdvisorUiState build() {
    return AdvisorUiState.initial();
  }

  Future<void> generateDailyOutfits() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = ref.read(authControllerProvider).valueOrNull;
      if (user == null) {
        throw const AuthException('Session expired. Please sign in again.');
      }

      final preferences = await ref.read(userPreferencesControllerProvider.future);
      final wardrobe = await ref.read(wardrobeControllerProvider.future);

      if (wardrobe.length < 3) {
        throw ValidationException(_needThreeItemsMessage(preferences.languageCode));
      }

      final location = await ref
          .read(locationServiceProvider)
          .getCurrentLocation()
          .catchError((_) => null);

      final weather = location != null
          ? await _weatherService.fetchWeatherByCoords(
              location.latitude,
              location.longitude,
              cityLabel: location.cityName,
            )
          : await _weatherService.fetchCurrentWeather(preferences.city);
      final result = await _fashionService.generateOutfits(
        wardrobe: wardrobe,
        weather: weather,
        preferences: preferences,
      );

      await ref.read(outfitHistoryControllerProvider.notifier).append(
            result.suggestions,
          );

      state = state.copyWith(
        isLoading: false,
        suggestions: result.suggestions,
        weather: weather,
        summary: result.summary,
        source: result.source,
        usedFallback: result.usedFallback,
        generatedAt: DateTime.now(),
      );
    } catch (error) {
      final message =
          error is AppException ? error.message : 'Unexpected error: $error';

      state = state.copyWith(
        isLoading: false,
        error: message,
      );
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  String _needThreeItemsMessage(String languageCode) {
    return switch (languageCode.toLowerCase()) {
      'fr' => 'Ajoute au moins 3 vetements dans ta garde-robe.',
      'de' => 'Fuege mindestens 3 Kleidungsstuecke in deinen Kleiderschrank hinzu.',
      'es' => 'Agrega al menos 3 prendas a tu guardarropa.',
      _ => 'Add at least 3 clothing items to your wardrobe.',
    };
  }
}
