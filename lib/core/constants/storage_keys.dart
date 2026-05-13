class StorageKeys {
  const StorageKeys._();

  static const String users = 'users';
  static const String currentUserId = 'current_user_id';

  static String wardrobe(String userId) => 'wardrobe_$userId';

  static String preferences(String userId) => 'preferences_$userId';

  static String history(String userId) => 'history_$userId';

  static String favorites(String userId) => 'favorites_$userId';

  static String weatherCache(String city) =>
      'weather_cache_${city.toLowerCase().trim()}';

  static String weatherCacheByCoords(double lat, double lon) =>
      'weather_cache_gps_${lat.toStringAsFixed(2)}_${lon.toStringAsFixed(2)}';
}

