import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../models/outfit_suggestion.dart';

class OutfitFavoritesRepository {
  const OutfitFavoritesRepository(this._prefs);

  final SharedPreferences _prefs;

  Future<List<OutfitSuggestion>> fetch(String userId) async {
    final raw = _prefs.getString(StorageKeys.favorites(userId));
    if (raw == null || raw.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .map((item) => OutfitSuggestion.fromJson(item as Map<String, dynamic>))
          .toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (_) {
      throw const StorageException('Could not read favorite outfits.');
    }
  }

  Future<void> save(String userId, List<OutfitSuggestion> favorites) async {
    final normalized = favorites.take(AppConstants.maxHistoryItems).toList();
    final payload = jsonEncode(normalized.map((item) => item.toJson()).toList());
    final success = await _prefs.setString(StorageKeys.favorites(userId), payload);

    if (!success) {
      throw const StorageException('Could not save favorite outfits.');
    }
  }
}
