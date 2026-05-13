import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../models/outfit_suggestion.dart';
import '../../auth/providers/auth_controller.dart';
import '../data/outfit_favorites_repository.dart';

final outfitFavoritesRepositoryProvider =
    Provider<OutfitFavoritesRepository>((ref) {
  return OutfitFavoritesRepository(ref.watch(sharedPreferencesProvider));
});

final outfitFavoritesControllerProvider = AsyncNotifierProvider<
    OutfitFavoritesController,
    List<OutfitSuggestion>>(OutfitFavoritesController.new);

class OutfitFavoritesController extends AsyncNotifier<List<OutfitSuggestion>> {
  OutfitFavoritesRepository get _repo =>
      ref.read(outfitFavoritesRepositoryProvider);

  @override
  Future<List<OutfitSuggestion>> build() async {
    final user = ref.watch(authControllerProvider).valueOrNull;
    if (user == null) {
      return [];
    }

    return _repo.fetch(user.id);
  }

  Future<void> toggle(OutfitSuggestion suggestion) async {
    final user = ref.read(authControllerProvider).valueOrNull;
    if (user == null) {
      return;
    }

    final current = await future;
    final hasFavorite = current.any((item) => item.id == suggestion.id);

    final updated = hasFavorite
        ? current.where((item) => item.id != suggestion.id).toList()
        : [suggestion, ...current];

    await _repo.save(user.id, updated);
    state = AsyncData(updated);
  }
}
