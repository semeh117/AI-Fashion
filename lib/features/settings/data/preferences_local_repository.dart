import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../models/user_preferences.dart';

class PreferencesLocalRepository {
  const PreferencesLocalRepository(this._prefs);

  final SharedPreferences _prefs;

  Future<UserPreferences> load(String userId) async {
    final raw = _prefs.getString(StorageKeys.preferences(userId));
    if (raw == null || raw.isEmpty) {
      return UserPreferences.initial();
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return UserPreferences.fromJson(decoded);
    } catch (_) {
      throw const StorageException('Impossible de lire les préférences.');
    }
  }

  Future<void> save(String userId, UserPreferences preferences) async {
    final payload = jsonEncode(preferences.toJson());
    final success = await _prefs.setString(StorageKeys.preferences(userId), payload);

    if (!success) {
      throw const StorageException('Impossible de sauvegarder les préférences.');
    }
  }
}

