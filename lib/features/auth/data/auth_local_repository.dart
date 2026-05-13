import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../models/app_user.dart';

class AuthLocalRepository {
  const AuthLocalRepository(this._prefs, this._uuid);

  final SharedPreferences _prefs;
  final Uuid _uuid;

  Future<AppUser> register({
    required String email,
    required String displayName,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = await _getUsers();

    final alreadyExists = users.any((user) => user.email == normalizedEmail);
    if (alreadyExists) {
      throw const AuthException('Cet email est déjà utilisé.');
    }

    final user = AppUser(
      id: _uuid.v4(),
      email: normalizedEmail,
      passwordHash: _hash(password),
      displayName: displayName.trim(),
      createdAt: DateTime.now(),
    );

    final updatedUsers = [...users, user];
    await _saveUsers(updatedUsers);
    await _prefs.setString(StorageKeys.currentUserId, user.id);

    return user;
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = await _getUsers();

    final user = users.where((item) => item.email == normalizedEmail).firstOrNull;
    if (user == null || user.passwordHash != _hash(password)) {
      throw const AuthException('Email ou mot de passe invalide.');
    }

    await _prefs.setString(StorageKeys.currentUserId, user.id);
    return user;
  }

  Future<void> signOut() async {
    await _prefs.remove(StorageKeys.currentUserId);
  }

  Future<AppUser?> currentUser() async {
    final currentUserId = _prefs.getString(StorageKeys.currentUserId);
    if (currentUserId == null || currentUserId.isEmpty) {
      return null;
    }

    final users = await _getUsers();
    return users.where((item) => item.id == currentUserId).firstOrNull;
  }

  Future<List<AppUser>> _getUsers() async {
    final raw = _prefs.getString(StorageKeys.users);
    if (raw == null || raw.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => AppUser.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      throw const StorageException('Impossible de lire les comptes locaux.');
    }
  }

  Future<void> _saveUsers(List<AppUser> users) async {
    final payload = jsonEncode(users.map((user) => user.toJson()).toList());
    final success = await _prefs.setString(StorageKeys.users, payload);
    if (!success) {
      throw const StorageException('Impossible d\'enregistrer le compte.');
    }
  }

  String _hash(String value) {
    return sha256.convert(utf8.encode(value)).toString();
  }
}

extension _FirstOrNullExtension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

