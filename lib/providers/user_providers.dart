import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/user_model.dart';
import '../data/repositories/user_repository.dart';

/// Single shared repository instance. Swappable in tests via
/// `ProviderScope(overrides: [userRepositoryProvider.overrideWithValue(...)])`.
final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository();
});

/// Drives the user list screen: loads all local users and exposes
/// create/delete actions that keep the list in sync.
class UsersController extends AsyncNotifier<List<UserModel>> {
  @override
  Future<List<UserModel>> build() {
    return ref.read(userRepositoryProvider).getAllUsers();
  }

  Future<void> createUser(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final repo = ref.read(userRepositoryProvider);
    await repo.createUser(trimmed);
    await refresh();
  }

  Future<void> deleteUser(String id) async {
    final repo = ref.read(userRepositoryProvider);
    await repo.deleteUser(id);
    await refresh();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(userRepositoryProvider).getAllUsers(),
    );
  }
}

final usersControllerProvider =
    AsyncNotifierProvider<UsersController, List<UserModel>>(
  UsersController.new,
);

/// Looks up a single user by id — used by every screen that's scoped to
/// one user (profile, record, generate, history).
final userByIdProvider =
    FutureProvider.family<UserModel?, String>((ref, userId) {
  return ref.read(userRepositoryProvider).getUserById(userId);
});
