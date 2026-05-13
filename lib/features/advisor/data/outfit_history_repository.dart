import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../models/outfit_suggestion.dart';

class OutfitHistoryRepository {
  const OutfitHistoryRepository(this._prefs);

  final SharedPreferences _prefs;

  Future<List<OutfitSuggestion>> fetch(String userId) async {
    final raw = _prefs.getString(StorageKeys.history(userId));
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
      throw const StorageException('Impossible de lire l\'historique outfits.');
    }
  }

  Future<void> save(
    String userId,
    List<OutfitSuggestion> suggestions,
  ) async {
    final current = await fetch(userId);
    final updated = [...suggestions, ...current]
        .take(AppConstants.maxHistoryItems)
        .toList();

    final payload = jsonEncode(updated.map((item) => item.toJson()).toList());
    final success = await _prefs.setString(StorageKeys.history(userId), payload);

    if (!success) {
      throw const StorageException('Impossible de sauvegarder l\'historique.');
    }
  }
}

