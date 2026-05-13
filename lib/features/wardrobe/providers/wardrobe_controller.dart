import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exceptions.dart';
import '../../../core/providers/core_providers.dart';
import '../../../models/clothing_item.dart';
import '../../auth/providers/auth_controller.dart';
import '../data/wardrobe_local_repository.dart';

final wardrobeRepositoryProvider = Provider<WardrobeLocalRepository>((ref) {
  return WardrobeLocalRepository(ref.watch(sharedPreferencesProvider));
});

final wardrobeControllerProvider = AsyncNotifierProvider<WardrobeController,
    List<ClothingItem>>(WardrobeController.new);

class WardrobeController extends AsyncNotifier<List<ClothingItem>> {
  WardrobeLocalRepository get _repo => ref.read(wardrobeRepositoryProvider);

  @override
  Future<List<ClothingItem>> build() async {
    final user = ref.watch(authControllerProvider).valueOrNull;
    if (user == null) {
      return [];
    }

    return _repo.fetch(user.id);
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = ref.read(authControllerProvider).valueOrNull;
      if (user == null) {
        return <ClothingItem>[];
      }
      return _repo.fetch(user.id);
    });
  }

  Future<void> addItem({
    required String name,
    required String imagePath,
    required ClothingCategory category,
    required List<String> colorNames,
    required String pattern,
    required String fabric,
    required List<String> seasons,
    required List<String> occasions,
    required List<String> styleTags,
  }) async {
    final user = ref.read(authControllerProvider).valueOrNull;
    if (user == null) {
      throw const AuthException('Connecte-toi pour ajouter des vêtements.');
    }

    final currentItems = await future;

    final newItem = ClothingItem(
      id: ref.read(uuidProvider).v4(),
      userId: user.id,
      name: name.trim(),
      imagePath: imagePath,
      category: category,
      colorNames: colorNames,
      pattern: pattern,
      fabric: fabric,
      seasons: seasons,
      occasions: occasions,
      styleTags: styleTags,
      createdAt: DateTime.now(),
    );

    final updated = [newItem, ...currentItems];
    await _repo.save(user.id, updated);
    state = AsyncData(updated);
  }

  Future<void> deleteItem(String itemId) async {
    final user = ref.read(authControllerProvider).valueOrNull;
    if (user == null) {
      return;
    }

    final currentItems = await future;
    final updated = currentItems.where((item) => item.id != itemId).toList();
    await _repo.save(user.id, updated);
    state = AsyncData(updated);
  }
}

