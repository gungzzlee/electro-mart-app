import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException, AuthState;

import '../../models/admin_user.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/repository_providers.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  final AdminUser? user;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => user != null && user!.role == UserRole.admin;

  AuthState copyWith({
    AdminUser? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(
    this._repository, {
    AdminUser? initialUser,
    SupabaseClient? supabaseClient,
  }) : super(AuthState(user: initialUser)) {
    if (supabaseClient != null) {
      _authSub = supabaseClient.auth.onAuthStateChange.listen((data) {
        if (data.event == AuthChangeEvent.signedOut && state.user != null) {
          state = const AuthState();
        }
      });
    }
  }

  final AuthRepository _repository;
  StreamSubscription<dynamic>? _authSub;

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  ({String email, String password}) get demoCredentials =>
      _repository.demoCredentials;

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final admin = await _repository.login(email: email, password: password);
      state = AuthState(user: admin, isLoading: false);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Terjadi kesalahan saat masuk. Coba lagi.',
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthState();
  }

  Future<AdminUser> updateProfile({
    required String name,
    required String phone,
  }) async {
    final updated = await _repository.updateProfile(name: name, phone: phone);
    state = state.copyWith(user: updated);
    return updated;
  }

  Future<void> changePassword({required String newPassword}) async {
    await _repository.changePassword(newPassword: newPassword);
  }

  Future<void> requestPasswordReset({required String email}) async {
    await _repository.requestPasswordReset(email: email);
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final useSupabase = ref.watch(useSupabaseBackendProvider);
  return AuthNotifier(
    ref.watch(authRepositoryProvider),
    initialUser: ref.watch(initialAdminUserProvider),
    supabaseClient: useSupabase ? ref.watch(supabaseClientProvider) : null,
  );
});
