import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../models/user_preferences.dart';
import '../../auth/providers/auth_controller.dart';
import '../data/preferences_local_repository.dart';

final preferencesRepositoryProvider = Provider<PreferencesLocalRepository>((ref) {
  return PreferencesLocalRepository(ref.watch(sharedPreferencesProvider));
});

final userPreferencesControllerProvider = AsyncNotifierProvider<
    UserPreferencesController,
    UserPreferences>(UserPreferencesController.new);

class UserPreferencesController extends AsyncNotifier<UserPreferences> {
  PreferencesLocalRepository get _repo => ref.read(preferencesRepositoryProvider);

  @override
  Future<UserPreferences> build() async {
    final user = ref.watch(authControllerProvider).valueOrNull;
    if (user == null) {
      return UserPreferences.initial();
    }

    return _repo.load(user.id);
  }

  Future<void> save(UserPreferences preferences) async {
    final user = ref.read(authControllerProvider).valueOrNull;
    if (user == null) {
      state = AsyncData(preferences);
      return;
    }

    state = const AsyncLoading();

    final nextState = await AsyncValue.guard(() async {
      await _repo.save(user.id, preferences);
      return preferences;
    });

    state = nextState;
  }
}

