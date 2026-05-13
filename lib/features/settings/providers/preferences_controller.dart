import 'package:flutter_dotenv/flutter_dotenv.dart';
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
    final prefs = user == null
        ? UserPreferences.initial()
        : await _repo.load(user.id);

    if (prefs.geminiApiKey.trim().isEmpty) {
      final envKey = dotenv.env['GEMINI_API_KEY'] ?? '';
      if (envKey.isNotEmpty) {
        return prefs.copyWith(geminiApiKey: envKey);
      }
    }

    return prefs;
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

