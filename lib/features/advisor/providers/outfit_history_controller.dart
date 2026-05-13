import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../models/outfit_suggestion.dart';
import '../../auth/providers/auth_controller.dart';
import '../data/outfit_history_repository.dart';

final outfitHistoryRepositoryProvider = Provider<OutfitHistoryRepository>((ref) {
  return OutfitHistoryRepository(ref.watch(sharedPreferencesProvider));
});

final outfitHistoryControllerProvider = AsyncNotifierProvider<
    OutfitHistoryController,
    List<OutfitSuggestion>>(OutfitHistoryController.new);

class OutfitHistoryController extends AsyncNotifier<List<OutfitSuggestion>> {
  OutfitHistoryRepository get _repo => ref.read(outfitHistoryRepositoryProvider);

  @override
  Future<List<OutfitSuggestion>> build() async {
    final user = ref.watch(authControllerProvider).valueOrNull;
    if (user == null) {
      return [];
    }

    return _repo.fetch(user.id);
  }

  Future<void> append(List<OutfitSuggestion> suggestions) async {
    final user = ref.read(authControllerProvider).valueOrNull;
    if (user == null || suggestions.isEmpty) {
      return;
    }

    await _repo.save(user.id, suggestions);
    ref.invalidateSelf();
    await future;
  }
}

