/// Peran akun pada ekosistem GUNG MART.
enum UserRole {
  admin('ADMIN'),
  customer('CUSTOMER');

  const UserRole(this.label);
  final String label;
}

/// Akun admin yang sedang login.
class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final DateTime createdAt;

  AdminUser copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    UserRole? role,
    DateTime? createdAt,
  }) {
    return AdminUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Data pelanggan yang selaras dengan `UserProfile` pada versi web.
class CustomerProfile {
  const CustomerProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.createdAt,
    this.avatarUrl,
    this.role = UserRole.customer,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final DateTime createdAt;
  final String? avatarUrl;
  final UserRole role;
  final bool isActive;

  CustomerProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    DateTime? createdAt,
    String? avatarUrl,
    UserRole? role,
    bool? isActive,
  }) {
    return CustomerProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
    );
  }
}

/// Alamat pengiriman pelanggan yang selaras dengan `Address` pada versi web.
class CustomerAddress {
  const CustomerAddress({
    required this.id,
    required this.userId,
    required this.recipientName,
    required this.phone,
    required this.fullAddress,
    required this.city,
    required this.province,
    required this.postalCode,
    required this.isPrimary,
  });

  final String id;
  final String userId;
  final String recipientName;
  final String phone;
  final String fullAddress;
  final String city;
  final String province;
  final String postalCode;
  final bool isPrimary;
}
