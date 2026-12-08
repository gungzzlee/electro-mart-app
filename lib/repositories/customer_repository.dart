import '../models/admin_user.dart';
import 'mock_store.dart';

/// Kontrak repository pelanggan admin.
abstract interface class CustomerRepository {
  Future<List<CustomerProfile>> getCustomers({String? searchQuery});
  Future<CustomerProfile?> getCustomerById(String customerId);
  Future<List<CustomerAddress>> getCustomerAddresses(String userId);
  Future<CustomerProfile> setCustomerActive({
    required String customerId,
    required bool isActive,
  });
}

class MockCustomerRepository implements CustomerRepository {
  MockCustomerRepository(this._store);

  final MockStore _store;

  @override
  Future<List<CustomerProfile>> getCustomers({String? searchQuery}) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final query = (searchQuery ?? '').trim().toLowerCase();

    return _store.customers.where((c) {
      if (query.isEmpty) return true;
      return c.name.toLowerCase().contains(query) ||
          c.email.toLowerCase().contains(query) ||
          c.phone.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Future<CustomerProfile?> getCustomerById(String customerId) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    for (final c in _store.customers) {
      if (c.id == customerId) {
        return c;
      }
    }
    return null;
  }

  @override
  Future<List<CustomerAddress>> getCustomerAddresses(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return _store.addresses.where((a) => a.userId == userId).toList();
  }

  @override
  Future<CustomerProfile> setCustomerActive({
    required String customerId,
    required bool isActive,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final index = _store.customers.indexWhere((c) => c.id == customerId);
    if (index == -1) {
      throw StateError('Pelanggan tidak ditemukan.');
    }

    final updated = _store.customers[index].copyWith(isActive: isActive);
    _store.customers[index] = updated;
    return updated;
  }
}
