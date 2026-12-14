import '../models/voucher.dart';

abstract interface class VoucherRepository {
  Future<List<Voucher>> getVouchers();
  Future<Voucher> createVoucher(VoucherInput input);
  Future<Voucher> updateVoucher(String id, VoucherInput input);
  Future<Voucher> setVoucherActive(String id, {required bool isActive});
  Future<void> deleteVoucher(String id);
}

class MockVoucherRepository implements VoucherRepository {
  final List<Voucher> _vouchers = [
    Voucher(
      id: 'vch-1',
      code: 'GUNGMART50K',
      title: 'Potongan Rp 50.000 Belanja Elektronik',
      description: 'Minimum belanja Rp 500.000 seluruh produk.',
      discountType: VoucherDiscountType.fixed,
      discountValue: 50000,
      minSubtotal: 500000,
      quota: 200,
      usedCount: 12,
      startsAt: DateTime.now().subtract(const Duration(days: 1)),
      endsAt: DateTime.now().add(const Duration(days: 30)),
      isActive: true,
    ),
  ];

  @override
  Future<List<Voucher>> getVouchers() async {
    return List<Voucher>.from(_vouchers);
  }

  @override
  Future<Voucher> createVoucher(VoucherInput input) async {
    final code = input.code.trim().toUpperCase();
    final title = input.title.trim();
    if (code.length < 3) {
      throw ArgumentError('Kode voucher minimal 3 karakter.');
    }
    if (title.isEmpty) {
      throw ArgumentError('Judul voucher wajib diisi.');
    }
    if (input.discountValue <= 0) {
      throw ArgumentError('Nilai potongan voucher harus lebih dari 0.');
    }
    if (input.discountType == VoucherDiscountType.percent &&
        input.discountValue > 100) {
      throw ArgumentError('Persentase voucher maksimal 100%.');
    }
    if (input.minSubtotal < 0) {
      throw ArgumentError('Minimal belanja tidak boleh negatif.');
    }
    if (!input.endsAt.isAfter(input.startsAt)) {
      throw ArgumentError('Tanggal berakhir harus setelah tanggal mulai.');
    }

    final created = Voucher(
      id: 'vch-${DateTime.now().millisecondsSinceEpoch}',
      code: code,
      title: title,
      description: input.description.trim(),
      discountType: input.discountType,
      discountValue: input.discountValue,
      maxDiscount: input.maxDiscount,
      minSubtotal: input.minSubtotal,
      quota: input.quota,
      usedCount: 0,
      startsAt: input.startsAt,
      endsAt: input.endsAt,
      isActive: input.isActive,
    );
    _vouchers.insert(0, created);
    return created;
  }

  @override
  Future<Voucher> updateVoucher(String id, VoucherInput input) async {
    final idx = _vouchers.indexWhere((v) => v.id == id);
    if (idx < 0) throw StateError('Voucher tidak ditemukan.');

    final code = input.code.trim().toUpperCase();
    final title = input.title.trim();
    if (code.length < 3) {
      throw ArgumentError('Kode voucher minimal 3 karakter.');
    }
    if (title.isEmpty) {
      throw ArgumentError('Judul voucher wajib diisi.');
    }
    if (input.discountValue <= 0) {
      throw ArgumentError('Nilai potongan voucher harus lebih dari 0.');
    }
    if (input.discountType == VoucherDiscountType.percent &&
        input.discountValue > 100) {
      throw ArgumentError('Persentase voucher maksimal 100%.');
    }
    if (input.minSubtotal < 0) {
      throw ArgumentError('Minimal belanja tidak boleh negatif.');
    }
    if (!input.endsAt.isAfter(input.startsAt)) {
      throw ArgumentError('Tanggal berakhir harus setelah tanggal mulai.');
    }
    if (_vouchers.any((v) => v.id != id && v.code == code)) {
      throw StateError('Kode voucher "$code" sudah digunakan.');
    }

    final old = _vouchers[idx];
    final updated = Voucher(
      id: old.id,
      code: code,
      title: title,
      description: input.description.trim(),
      discountType: input.discountType,
      discountValue: input.discountValue,
      maxDiscount: input.maxDiscount,
      minSubtotal: input.minSubtotal,
      quota: input.quota,
      usedCount: old.usedCount,
      startsAt: input.startsAt,
      endsAt: input.endsAt,
      isActive: input.isActive,
    );
    _vouchers[idx] = updated;
    return updated;
  }

  @override
  Future<Voucher> setVoucherActive(String id, {required bool isActive}) async {
    final idx = _vouchers.indexWhere((v) => v.id == id);
    if (idx < 0) throw StateError('Voucher tidak ditemukan.');
    final old = _vouchers[idx];
    final next = Voucher(
      id: old.id,
      code: old.code,
      title: old.title,
      description: old.description,
      discountType: old.discountType,
      discountValue: old.discountValue,
      maxDiscount: old.maxDiscount,
      minSubtotal: old.minSubtotal,
      quota: old.quota,
      usedCount: old.usedCount,
      startsAt: old.startsAt,
      endsAt: old.endsAt,
      isActive: isActive,
    );
    _vouchers[idx] = next;
    return next;
  }

  @override
  Future<void> deleteVoucher(String id) async {
    _vouchers.removeWhere((v) => v.id == id);
  }
}
