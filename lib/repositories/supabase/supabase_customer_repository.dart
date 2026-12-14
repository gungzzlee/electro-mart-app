import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/admin_user.dart';
import '../customer_repository.dart';

class SupabaseCustomerRepository implements CustomerRepository {
  SupabaseCustomerRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<CustomerProfile>> getCustomers({String? searchQuery}) async {
    final rows = await _client
        .from('profiles')
        .select('id, name, email, phone, avatar_url, role, is_active, created_at')
        .eq('role', 'customer')
        .order('created_at', ascending: false);

    final query = (searchQuery ?? '').trim().toLowerCase();
    return (rows as List<dynamic>)
        .map((raw) => _mapCustomer(raw as Map<String, dynamic>))
        .where((c) {
      if (query.isEmpty) return true;
      return c.name.toLowerCase().contains(query) ||
          c.email.toLowerCase().contains(query) ||
          c.phone.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Future<CustomerProfile?> getCustomerById(String customerId) async {
    final row = await _client
        .from('profiles')
        .select('id, name, email, phone, avatar_url, role, is_active, created_at')
        .eq('id', customerId)
        .maybeSingle();

    if (row == null) return null;
    return _mapCustomer(row);
  }

  @override
  Future<List<CustomerAddress>> getCustomerAddresses(String userId) async {
    final rows = await _client
        .from('addresses')
        .select(
          'id, user_id, recipient_name, phone, full_address, city, province, postal_code, is_primary',
        )
        .eq('user_id', userId)
        .order('is_primary', ascending: false)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>).map((raw) {
      final map = raw as Map<String, dynamic>;
      return CustomerAddress(
        id: map['id'].toString(),
        userId: map['user_id'].toString(),
        recipientName: (map['recipient_name'] ?? '').toString(),
        phone: (map['phone'] ?? '').toString(),
        fullAddress: (map['full_address'] ?? '').toString(),
        city: (map['city'] ?? '').toString(),
        province: (map['province'] ?? '').toString(),
        postalCode: (map['postal_code'] ?? '').toString(),
        isPrimary: map['is_primary'] == true,
      );
    }).toList();
  }

  @override
  Future<CustomerProfile> setCustomerActive({
    required String customerId,
    required bool isActive,
  }) async {
    final row = await _client
        .from('profiles')
        .update({'is_active': isActive})
        .eq('id', customerId)
        .select('id, name, email, phone, avatar_url, role, is_active, created_at')
        .single();

    return _mapCustomer(row);
  }

  CustomerProfile _mapCustomer(Map<String, dynamic> row) {
    final roleStr = (row['role'] ?? 'customer').toString().toLowerCase();
    return CustomerProfile(
      id: row['id'].toString(),
      name: (row['name'] ?? 'Pelanggan').toString(),
      email: (row['email'] ?? '').toString(),
      phone: (row['phone'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((row['created_at'] ?? '').toString()) ?? DateTime.now(),
      avatarUrl: row['avatar_url']?.toString(),
      role: roleStr == 'admin' ? UserRole.admin : UserRole.customer,
      isActive: row['is_active'] != false,
    );
  }
}
