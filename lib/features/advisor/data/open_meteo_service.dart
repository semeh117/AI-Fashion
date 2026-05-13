import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/network/network_info.dart';
import '../../../models/weather_info.dart';

class OpenMeteoService {
  const OpenMeteoService(this._dio, this._networkInfo, this._prefs);

  final Dio _dio;
  final NetworkInfo _networkInfo;
  final SharedPreferences _prefs;

  Future<WeatherInfo> fetchWeatherByCoords(
    double latitude,
    double longitude, {
    String cityLabel = 'Current Location',
  }) async {
    final cacheKey = StorageKeys.weatherCacheByCoords(latitude, longitude);
    final cached = _readCache(cacheKey);

    if (!await _networkInfo.isConnected) {
      if (cached != null) return cached;
      throw const NetworkException('Pas de connexion internet pour la météo.');
    }

    try {
      final weatherResponse = await _dio.get(
        AppConstants.openMeteoForecastUrl,
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          'current': 'temperature_2m,weather_code',
          'timezone': 'auto',
        },
      );

      if ((weatherResponse.statusCode ?? 500) >= 400) {
        throw const ApiException('Erreur API forecast météo.');
      }

      final weatherData = weatherResponse.data as Map<String, dynamic>;
      final current = weatherData['current'] as Map<String, dynamic>?;
      if (current == null) {
        throw const ApiException('Données météo actuelles indisponibles.');
      }

      final temperature = (current['temperature_2m'] as num).toDouble();
      final weatherCodeRaw = current['weather_code'] ?? current['weathercode'] ?? 0;
      final weatherCode = weatherCodeRaw is num
          ? weatherCodeRaw.toInt()
          : int.tryParse(weatherCodeRaw.toString()) ?? 0;

      final info = WeatherInfo(
        city: cityLabel,
        temperatureC: temperature,
        weatherCode: weatherCode,
        description: _weatherDescription(weatherCode),
        fetchedAt: DateTime.now(),
      );

      await _prefs.setString(cacheKey, jsonEncode(info.toJson()));
      return info;
    } on DioException {
      if (cached != null) return cached;
      throw const NetworkException('Timeout météo. Vérifie la connexion internet.');
    } catch (error) {
      if (error is AppException) rethrow;
      if (cached != null) return cached;
      throw ApiException('Erreur météo: $error');
    }
  }

  Future<WeatherInfo> fetchCurrentWeather(String city) async {
    final normalizedCity = city.trim();
    final cacheKey = StorageKeys.weatherCache(normalizedCity);
    final cached = _readCache(cacheKey);

    if (!await _networkInfo.isConnected) {
      if (cached != null) {
        return cached;
      }
      throw const NetworkException('Pas de connexion internet pour la météo.');
    }

    try {
      final geocodingResponse = await _dio.get(
        AppConstants.openMeteoGeocodingUrl,
        queryParameters: {
          'name': normalizedCity,
          'count': 1,
          'language': 'en',
          'format': 'json',
        },
      );

      if ((geocodingResponse.statusCode ?? 500) >= 400) {
        throw const ApiException('Erreur API géocoding météo.');
      }

      final geocodingData = geocodingResponse.data as Map<String, dynamic>;
      final results = (geocodingData['results'] as List<dynamic>?) ?? [];

      if (results.isEmpty) {
        throw ValidationException('Ville "$normalizedCity" introuvable.');
      }

      final first = results.first as Map<String, dynamic>;
      final latitude = (first['latitude'] as num).toDouble();
      final longitude = (first['longitude'] as num).toDouble();
      final resolvedCity = first['name'] as String? ?? normalizedCity;

      final weatherResponse = await _dio.get(
        AppConstants.openMeteoForecastUrl,
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          'current': 'temperature_2m,weather_code',
          'timezone': 'auto',
        },
      );

      if ((weatherResponse.statusCode ?? 500) >= 400) {
        throw const ApiException('Erreur API forecast météo.');
      }

      final weatherData = weatherResponse.data as Map<String, dynamic>;
      final current = weatherData['current'] as Map<String, dynamic>?;
      if (current == null) {
        throw const ApiException('Données météo actuelles indisponibles.');
      }

      final temperature = (current['temperature_2m'] as num).toDouble();
      final weatherCodeRaw = current['weather_code'] ?? current['weathercode'] ?? 0;
      final weatherCode = weatherCodeRaw is num
          ? weatherCodeRaw.toInt()
          : int.tryParse(weatherCodeRaw.toString()) ?? 0;

      final info = WeatherInfo(
        city: resolvedCity,
        temperatureC: temperature,
        weatherCode: weatherCode,
        description: _weatherDescription(weatherCode),
        fetchedAt: DateTime.now(),
      );

      await _prefs.setString(cacheKey, jsonEncode(info.toJson()));
      return info;
    } on DioException {
      if (cached != null) {
        return cached;
      }
      throw const NetworkException('Timeout météo. Vérifie la connexion internet.');
    } catch (error) {
      if (error is AppException) {
        rethrow;
      }
      if (cached != null) {
        return cached;
      }
      throw ApiException('Erreur météo: $error');
    }
  }

  WeatherInfo? _readCache(String cacheKey) {
    final raw = _prefs.getString(cacheKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      return WeatherInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  String _weatherDescription(int code) {
    switch (code) {
      case 0:
        return 'Ciel dégagé';
      case 1:
      case 2:
      case 3:
        return 'Nuageux';
      case 45:
      case 48:
        return 'Brume';
      case 51:
      case 53:
      case 55:
      case 61:
      case 63:
      case 65:
        return 'Pluie';
      case 71:
      case 73:
      case 75:
        return 'Neige';
      case 95:
      case 96:
      case 99:
        return 'Orage';
      default:
        return 'Temps variable';
    }
  }
}

