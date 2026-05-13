import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../models/app_user.dart';
import '../data/auth_local_repository.dart';

final authRepositoryProvider = Provider<AuthLocalRepository>((ref) {
  return AuthLocalRepository(
    ref.watch(sharedPreferencesProvider),
    ref.watch(uuidProvider),
  );
});

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);

class AuthController extends AsyncNotifier<AppUser?> {
  AuthLocalRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<AppUser?> build() async {
    return _repo.currentUser();
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.login(email: email, password: password),
    );
  }

  Future<void> signUp({
    required String email,
    required String displayName,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.register(
        email: email,
        displayName: displayName,
        password: password,
      ),
    );
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AsyncData(null);
  }
}

