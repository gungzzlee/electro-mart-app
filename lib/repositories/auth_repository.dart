import '../models/admin_user.dart';
import 'mock_store.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Kontrak repository autentikasi admin agar mudah diganti ke REST/GraphQL API.
abstract interface class AuthRepository {
  Future<AdminUser?> getCurrentAdmin();
  Future<AdminUser> login({
    required String email,
    required String password,
  });
  Future<void> logout();
  Future<AdminUser> updateProfile({
    required String name,
    required String phone,
  });
  Future<void> changePassword({required String newPassword});
  Future<void> requestPasswordReset({required String email});
  ({String email, String password}) get demoCredentials;
}

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._store);

  final MockStore _store;
  AdminUser? _session;

  static const String demoEmail = 'admin@gungmart.id';
  static const String demoPassword = 'admin12345';

  @override
  ({String email, String password}) get demoCredentials => (
        email: demoEmail,
        password: demoPassword,
      );

  @override
  Future<AdminUser?> getCurrentAdmin() async {
    return _session;
  }

  @override
  Future<AdminUser> login({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 280));
    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw const AuthException('Email dan password wajib diisi.');
    }

    // Tolak jika email terdaftar sebagai pelanggan (role bukan ADMIN).
    final isCustomerEmail = _store.customers.any(
      (c) => c.email.toLowerCase() == normalizedEmail,
    );
    if (isCustomerEmail) {
      throw const AuthException(
        'Akses ditolak. Hanya akun dengan role ADMIN yang dapat masuk.',
      );
    }

    if (normalizedEmail != demoEmail || password != demoPassword) {
      throw const AuthException('Email atau password admin salah.');
    }

    _session = _store.adminAccount;
    return _session!;
  }

  @override
  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    _session = null;
  }

  @override
  Future<AdminUser> updateProfile({
    required String name,
    required String phone,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const AuthException('Nama admin wajib diisi.');
    }
    _store.adminAccount = _store.adminAccount.copyWith(
      name: trimmedName,
      phone: phone.trim(),
    );
    _session = _store.adminAccount;
    return _session!;
  }

  @override
  Future<void> changePassword({required String newPassword}) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (newPassword.length < 8) {
      throw const AuthException('Password baru minimal 8 karakter.');
    }
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final norm = email.trim().toLowerCase();
    if (norm.isEmpty || !norm.contains('@')) {
      throw const AuthException('Masukkan alamat email yang valid.');
    }
  }
}
