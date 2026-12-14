import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;

import '../../models/admin_user.dart';
import '../auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  ({String email, String password}) get demoCredentials => (
        email: '',
        password: '',
      );

  @override
  Future<AdminUser?> getCurrentAdmin() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    try {
      final profile = await _client
          .from('profiles')
          .select('id, name, email, phone, role, is_active, created_at')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null) {
        await _client.auth.signOut();
        return null;
      }

      final roleStr = (profile['role'] ?? 'customer').toString().toLowerCase();
      final isActive = profile['is_active'] != false;
      if (roleStr != 'admin' || !isActive) {
        await _client.auth.signOut();
        return null;
      }

      return _mapAdminUser(profile, user);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<AdminUser> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw const AuthException('Email dan password wajib diisi.');
    }

    AuthResponse authRes;
    try {
      authRes = await _client.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );
    } on AuthApiException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('invalid login') || msg.contains('invalid credentials')) {
        throw const AuthException('Email atau password admin salah.');
      }
      throw AuthException(e.message);
    } catch (_) {
      throw const AuthException('Gagal menghubungi server autentikasi.');
    }

    final user = authRes.user;
    if (user == null) {
      throw const AuthException('Email atau password admin salah.');
    }

    Map<String, dynamic>? profile;
    try {
      profile = await _client
          .from('profiles')
          .select('id, name, email, phone, role, is_active, created_at')
          .eq('id', user.id)
          .maybeSingle();
    } catch (_) {
      await logout();
      throw const AuthException('Gagal memuat profil admin. Coba lagi.');
    }

    if (profile == null) {
      await _client.auth.signOut();
      throw const AuthException('Profil admin tidak ditemukan.');
    }

    final roleStr = (profile['role'] ?? 'customer').toString().toLowerCase();
    if (roleStr != 'admin') {
      await _client.auth.signOut();
      throw const AuthException(
        'Akses ditolak. Hanya akun dengan role ADMIN yang dapat masuk.',
      );
    }

    if (profile['is_active'] == false) {
      await _client.auth.signOut();
      throw const AuthException('Akun admin ini sedang dinonaktifkan.');
    }

    return _mapAdminUser(profile, user);
  }

  @override
  Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Abaikan error network saat keluar dari sesi lokal.
    }
  }

  @override
  Future<AdminUser> updateProfile({
    required String name,
    required String phone,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Sesi admin tidak ditemukan.');
    }
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const AuthException('Nama admin wajib diisi.');
    }
    final trimmedPhone = phone.trim();

    final updatedRow = await _client
        .from('profiles')
        .update({
          'name': trimmedName,
          'phone': trimmedPhone,
        })
        .eq('id', user.id)
        .select('id, name, email, phone, role, is_active, created_at')
        .single();

    try {
      await _client.auth.updateUser(
        UserAttributes(data: {'name': trimmedName, 'phone': trimmedPhone}),
      );
    } catch (_) {
      // Metadata auth bersifat opsional dibanding tabel profiles.
    }

    return _mapAdminUser(updatedRow, user);
  }

  @override
  Future<void> changePassword({required String newPassword}) async {
    if (newPassword.length < 8) {
      throw const AuthException('Password baru minimal 8 karakter.');
    }
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !normalized.contains('@')) {
      throw const AuthException('Masukkan alamat email yang valid.');
    }
    await _client.auth.resetPasswordForEmail(normalized);
  }

  AdminUser _mapAdminUser(Map<String, dynamic> profile, User user) {
    final createdAtRaw = profile['created_at']?.toString() ?? user.createdAt;
    return AdminUser(
      id: profile['id'].toString(),
      name: (profile['name'] ?? 'Admin GUNG MART').toString(),
      email: (profile['email'] ?? user.email ?? '').toString(),
      phone: (profile['phone'] ?? '').toString(),
      role: UserRole.admin,
      createdAt: DateTime.tryParse(createdAtRaw) ?? DateTime.now(),
    );
  }
}
