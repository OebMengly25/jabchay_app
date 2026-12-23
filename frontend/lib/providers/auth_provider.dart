import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import '../services/api_client.dart';
import 'service_providers.dart';

/// Signed-in state. `AsyncData(AuthState())` with a null user = signed out.
class AuthState {
  const AuthState({this.user});

  final AppUser? user;

  bool get isSignedIn => user != null;
  bool get hasDeliveryDetails => user?.hasDeliveryDetails ?? false;
}

class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final storage = ref.read(tokenStorageProvider);
    final token = await storage.read();
    if (token == null || token.isEmpty) return const AuthState();

    try {
      final user = await ref.read(authServiceProvider).me();
      return AuthState(user: user);
    } on DioException catch (e) {
      // Expired/invalid token -> clean it up and treat as signed out
      if (e.response?.statusCode == 401) {
        await storage.delete();
        return const AuthState();
      }
      rethrow; // network problems surface as AsyncError with a retry
    }
  }

  /// Returns null on success, or an error message to display.
  Future<String?> signIn({required String email, required String password}) =>
      _run(() async {
        final result = await ref
            .read(authServiceProvider)
            .login(email: email, password: password);
        await ref.read(tokenStorageProvider).write(result.token);
        state = AsyncData(AuthState(user: result.user));
      });

  /// Returns null on success, or an error message to display.
  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      _run(() async {
        final result = await ref.read(authServiceProvider).register(
              name: name,
              email: email,
              password: password,
            );
        await ref.read(tokenStorageProvider).write(result.token);
        state = AsyncData(AuthState(user: result.user));
      });

  /// Saves phone + address. Returns null on success or an error message.
  Future<String?> saveDeliveryDetails({
    required String phone,
    required String address,
  }) =>
      _run(() async {
        final updated = await ref
            .read(authServiceProvider)
            .updateMe(phone: phone, address: address);

        final previousUser = state.value?.user;
        state = AsyncData(
          AuthState(
            user: previousUser?.copyWith(
                  phone: updated.phone,
                  address: updated.address,
                ) ??
                updated,
          ),
        );
      });

  Future<void> signOut() async {
    await ref.read(tokenStorageProvider).delete();
    state = const AsyncData(AuthState());
  }

  /// Re-runs the initial token restore (used by the error view).
  void retry() => ref.invalidateSelf();

  /// Runs an auth action and converts failures into user-facing messages.
  Future<String?> _run(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } catch (e) {
      return ApiClient.messageOf(e);
    }
  }
}

final authProvider =
    AsyncNotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
